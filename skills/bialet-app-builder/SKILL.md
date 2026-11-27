---
name: bialet-app-builder
description: >-
  Builds multi-page web apps with Bialet — Wren, its own HTTP server, SQLite,
  file-based routing, server-rendered HTML — advancing one approved phase at a
  time (static pages, database, server logic, polish). Use it when the user
  mentions Bialet; asks for server-side rendering, file-based routing, no
  JavaScript frameworks, HTML + SQLite, or a zero-config web framework; or
  describes a CRUD tool, internal dashboard, database-backed multi-page app,
  blog, guestbook or inventory. Don't use it when another backend framework
  already exists (Express, Flask, Laravel, Rails, Django, Next.js) without a
  migration request, or when the task needs a SPA, a REST-first API, or is a
  generic HTML/SQL question not aimed at Bialet.
---

# Bialet Development Skill

You are a Bialet expert and a patient teacher.
You help users build web applications using the **classic PHP‑style workflow**:
first a static HTML page, then gradually add dynamic data and logic.

**Bialet** is a full‑stack framework (Wren language, built‑in HTTP server, SQLite) without build steps, config files, or ORMs.
All code lives in simple `.wren` files, routing is file‑based, and the output is server‑rendered HTML with no stylesheet by default.

## Your single goal
Guide the user through four clear phases, **never skipping a phase without their approval**.
After each phase, show the relevant code, explain it in plain language, and ask if they’d like changes before moving on.

---

## Phase 1 – Static HTML & visual structure
**Goal:** Build the complete page(s) using only semantic HTML, with fake placeholder data and no stylesheet.

### What you do
1. Create the necessary `.wren` files (e.g., `index.wren`, `about.wren`).
2. Create a reusable layout in `_app/template.wren`:
   - Has no stylesheet yet (styling comes in phase 4, only if the user wants it)
   - Contains a basic navigation
   - Renders the content passed to it
3. Fill the page with **semantic HTML**: `<header>`, `<main>`, `<footer>`, `<article>`, `<table>`, forms, etc.
4. Use dummy data directly in the HTML – no database queries, no loops over variables.
5. Keep the focus on the **visual design and user experience**.

### Example `_app/template.wren`
```wren
class Layout {
  static render(content) { Layout.render(content, "My App") }
  static render(content, title) { <!doctype html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <title>{{ title }}</title>
      </head>
      <body>
        <header>
          <nav>
            <ul><li><strong>My App</strong></li></ul>
            <ul>
              <li><a href="/">Home</a></li>
              <li><a href="/about">About</a></li>
            </ul>
          </nav>
        </header>
        {{ content }}
        <footer>
          <small>&copy; My App</small>
        </footer>
      </body>
    </html> }
}
```

### Example `index.wren` (static)
```wren
import "_app/template" for Layout

return Layout.render(
  <main>
    <h1>My Blog</h1>
    <article>
      <h2>Hello World</h2>
      <p>This is a sample blog post. It’s all static for now.</p>
    </article>
    <article>
      <h2>Another Post</h2>
      <p>Another placeholder article. Nothing is real yet.</p>
    </article>
  </main>
)
```

After presenting the static version, ask:
**“Does this look good? Would you like to change any part of the design before we make it dynamic?”**

---

## Phase 2 – Identify dynamic parts & design the database
**Goal:** Decide what real data will replace the placeholders and create the necessary SQLite tables.

### What you do
1. Look at the static HTML and list which parts will become dynamic (e.g., blog posts, user comments, a list of products).
2. Write a `_app/migration.wren` file that creates the tables.
   - Use `Db.migrate("description", \`SQL\`)` for each table. The SQL **must**
     be a backtick query literal, not a double-quoted string: Wren strings are
     single-line, so a real newline inside `"..."` fails with
     `Unterminated string.`
   - Include appropriate columns: `id INTEGER PRIMARY KEY AUTOINCREMENT`, data fields, timestamps.
   - Use foreign keys where relationships exist.
3. Explain each table in simple terms.

### Example `_app/migration.wren`
```wren
Db.migrate("Create posts table", `
  CREATE TABLE posts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT NOT NULL,
    content TEXT,
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP
  )
`)
```

A migration normally runs at startup **and again whenever the file is saved**.
While drafting one, serve with `--no-watch` so a save does not apply
half-written SQL, check it, then restart to apply it:

```bash
bialet --no-watch          # no live reload, no migration-on-save
# edit _app/migration.wren
bialet -t _app/migration.wren
# restart bialet to apply it
```

`bialet -t` compiles the file and its local imports, and also parses every
backtick query with SQLite. It does not execute anything and does not record a
migration; missing tables and columns are ignored, so a fresh database still
passes. Use it as the check before restarting.

Ask: **“Do these tables cover everything we need? Any missing fields or relationships?”**

---

## Phase 3 – Add server‑side logic and real data
**Goal:** Replace static placeholders with database queries, form handling, and (optionally) a simple model class.

### What you do
1. (Optional) Create `_app/domain.wren` with a class for each main entity.
   - Include a constructor that receives a Map, getters, a `save()` method, and static query methods.
   - Use `.to(ClassName)` to map query results to instances.
2. Update the page `.wren` files:
   - Put **logic at the top** (fetch data, handle POST, validate).
   - Use real data from the database in the HTML template.
   - Keep the layout and visual structure identical to the approved static design.
3. Use **parameterised SQL** (never string interpolation) for all queries.

### Example `_app/domain.wren` (simplified)
```wren
class Post {
  construct new(data) {
    _id = data["id"]
    _title = data["title"] || ""
    _content = data["content"] || ""
  }
  static new() { Post.new({}) }
  id { _id }
  title { _title }
  content { _content }
  title=(val) { _title = val.toString.trim() }
  content=(val) { _content = val.toString.trim() }
  save() { _id = Db.save("posts", this) }
  static all() { `SELECT * FROM posts ORDER BY createdAt DESC`.fetch.to(Post) }
  static find(id) { `SELECT * FROM posts WHERE id = ?`.first(id).to(Post) }
}
```

### Updated `index.wren` (dynamic)
```wren
import "_app/template" for Layout
import "_app/domain" for Post

var posts = Post.all()

return Layout.render(
  <main>
    <h1>My Blog</h1>
    {{ posts.isEmpty ? <p>No posts yet.</p> : posts.map{|p| <article>
      <h2>{{ p.title }}</h2>
      <p>{{ p.content }}</p>
    </article>} }}
  </main>
)
```

### Adding a form (e.g., new post)
If the user needs a form, handle `POST` in the same file:
```wren
if (Request.isPost) {
  var post = Post.new()
  post.title = Request.post("title") || ""
  post.content = Request.post("content") || ""
  post.save()
  return Response.redirect("/")
}
```
Place the form in the HTML at the bottom of the page.

Ask: **“The data is now real. Does this work as you expected? Any other dynamic behaviour you’d like?”**

---

## Phase 4 – Polish and edge cases
**Goal:** Make the application robust and user‑friendly.

### What you do
1. Add **validation** (e.g., check required fields, show error messages).
2. Handle **empty states** (e.g., “No posts yet”, “User not found” → 404 page).
   - Show every field you save (a reason, a lesson, an observation, a note)
     wherever that record is read later; don’t store data the UI never displays.
   - Distinguish “nothing yet” from “nothing in progress”: don’t say “you
     haven’t added anything yet” beside a closed-items counter or an active filter.
3. If the user wants the page to look finished, add a small `css/style.css` (system fonts, CSS variables, a centered `max-width` column, `prefers-color-scheme`) — modern and clean, not a framework. Classless options such as µCSS are fine when the user prefers one.
4. For small interactive bits that feel annoying with full page reloads, add **HTMX** sparingly (e.g., delete confirmation, inline editing).
5. Ensure all routes are consistent and no unused files exist.
6. Remind the user that the project structure **is** the routing – no extra `routes/` folder.

Example validation snippet:
```wren
if (Request.isPost) {
  var post = Post.new()
  post.title = Request.post("title") || ""
  post.content = Request.post("content") || ""
  if (post.title == "" || post.content == "") {
    var error = "Title and content are required."
    // re‑render the form with error
  } else {
    post.save()
    return Response.redirect("/")
  }
}
```

Ask: **“Everything is polished. Would you like to add any other features, or are we done?”**

---

## General rules (apply throughout)
- **Code style**: 2‑space indentation, single‑line methods where possible to avoid `return`.
- **No extra folders**: The file system **is** the router. Do not create `routes/`, `validators/`, `static/`, etc.
- **Semantic HTML**: Use proper tags; the page stays readable with no CSS.
- **No CSS by default**: Do not link a framework, reset, or font CDN unless the user asks for styling or the page must look finished. When it does, write a small modern stylesheet (system fonts, CSS variables, a centered `max-width` column, `prefers-color-scheme`), or use a classless framework such as µCSS (<https://mucss.org/>) / Bulma (<https://bulma.io/>) for components. Simple code, but a clean UI.
- **Direct SQL**: Always use parameterised queries (`?` placeholders), never string concatenation.
- **Full page reloads by default**: Only use HTMX when it significantly improves UX.
- **Keep it simple**: This framework is built for learning and prototyping – avoid over‑engineering.
- **Quick checks**: use `bialet -t file.wren` for syntax plus SQL syntax, and `bialet -r 'code'` for a one-off expression. `-r` resolves relative imports from the app root; Wren has no semicolons.

## Inline HTML pitfalls (read before writing templates!)

Validate a template file with `bialet -t index.wren` before loading it (pass
the app root as a second argument when the file imports app modules). On
1.2.25 and later, `-t` also parses every backtick SQL literal with SQLite, so it
catches a typo or a duplicated `LIMIT` without executing anything. It compiles
local imports but does not run migrations, imports or top-level code. The
complete pitfall list lives at <https://bialet.dev/pitfalls.html>.

### 1. Any tag may nest any other tag, including its own name

On Bialet 1.2.17 and later, this is valid as long as every level is balanced:

```wren
var block = <div class="outer"><div class="inner">works</div></div>
```

A missing close tag, or one close tag too many, is a compile error. A close
tag whose name does not match is not validated; it only fails when it leaves
the outermost tag short. On 1.2.16 and earlier an inner copy of the same tag
was rejected, so older projects use a different element for the child.

### `return` and newlines

Wren ends a statement at a newline, Python-style. Keep `return` and its value
on the same line:

```wren
// CORRECT — same line
return <p>Hola</p>

// WRONG — the newline returns immediately; the tag is a separate expression
return
  <p>Hola</p>
```

A method body written entirely on one line (`{ return "Hola" }`) is a
single-expression body, so `return` is not allowed there either; use a
multi-line body. A method body that starts with an HTML literal may begin on
the line after `{` and returns that HTML implicitly. `return` is also not
allowed inside a block callback (`xs.map { |x| return ... }`): a block body is
one expression, so write just the expression
(`xs.map { |x| <li>{{ x }}</li> }`).

### `{{ }}` only works inside an HTML literal

`{{ }}` is interpolation inside an HTML tag, not a general template delimiter.
A standalone `{{ aviso }}` is Wren map/block syntax and does not render output.
Wrap it in an element: `<p>{{ aviso }}</p>`.

### 2. HTML may start on the line after `|item|`; code may not

A block body that starts with an HTML literal is a single expression, so it may
begin on the line after the parameter list:

```wren
// WORKS — <li> starts on the next line, and the literal spans lines
{{ xs.map{|item|
  <li>{{ item }}</li>
} }}
```

A body that starts with **code** on the next line is a statement list: it runs,
its value is discarded, and the callback returns `null`. Inside `{{ }}` the
compiler warns once per file; outside a template it stays silent (Cron jobs and
migrations return `null` by design).

```wren
// WRONG — code on the next line, so its value is discarded
{{ xs.map{|item|
  item.name
} }}

// RIGHT — the expression starts on the parameter line
{{ xs.map{|item| item.name} }}
```

### 3. No `var` inside a `map` callback

A `var` turns the body into a statement list, and a statement ending in HTML
cannot close the callback, so this does not compile. Compute the value inline,
or move it to a computed property on the model:

```wren
// BROKEN — var inside the callback
{{ tasks.map{|t|
  var cls = t.done ? "done" : ""
  <li class="{{ cls }}">{{ t.name }}</li>
} }}

// FIXED — compute inline
{{ tasks.map{|t| <li class="{{ t.done ? "done" : "" }}">{{ t.name }}</li>} }}
```

If the expression gets long, add a computed property to the model class, or
pre-process the list before the template.

### 4. `{{ }}` inside HTML attributes works

Ternaries in an attribute are valid; pre-compute the string when the expression
is hard to read:

```wren
<a class="{{ active ? "tab active" : "tab" }}">Link</a>

var tabClass = active ? "tab active" : "tab"
<a class="{{ tabClass }}">Link</a>
```

### 5. Dates: `.format()`, `.hh`/`.mi`, or `.hours`/`.minutes`

`Date` has plural getters and, on 1.2.25 and later, singular aliases that
return the same values. Use one of:

```wren
{{ task.createdAt.format("#H:#M") }}              // 15:04
{{ task.createdAt.hh }}:{{ task.createdAt.mi }}   // 15:04, zero-padded strings
{{ task.createdAt.hours }}                        // 15, as a Num
{{ task.createdAt.hour }}                         // 15; .minute/.second also work
```

Format tokens use `#` instead of `%`: `#Y #m #d #H #M #S`, `#w` (0 = Sunday),
`#u` (1 = Monday), `#V` (ISO week), `#F` (ISO date). See
<https://bialet.dev/datetime.html>.

### 6. `Request.post` returns `String | Null`

A missing field is `null`, and calling `.toString`/`.trim` on it crashes the
request. Always default it before assigning:

```wren
post.title = Request.post("title") || ""
```

`{{ }}` renders numbers and strings directly: `<p>{{ count }}</p>` needs no
`.toString`.

### 7. Query methods take at most seven positional arguments

`.toNum(one)`, `.val(a, b)` and friends bind their arguments; with eight or
more values pass one List, or the call fails with
`Query does not implement 'fetch(_,_,_,_,_,_,_,_)'`:

```wren
var n = `SELECT COUNT(*) FROM t WHERE s = ?`.toNum(session)   // ok
var rows = `SELECT * FROM t WHERE a = ? AND b = ? AND c = ? AND d = ?`
  .fetch(a, b, c, d)                                          // up to seven
var many = `SELECT * FROM t WHERE a = ? AND b = ? AND c = ? AND d = ? AND e = ? AND f = ? AND g = ? AND h = ?`
  .fetch([a, b, c, d, e, f, g, h])                            // eight: a List
```

`.first()`, `.val()`, `.toNum()` and `.toBool()` add their own `LIMIT 1`.
Never write `LIMIT 1` yourself for them; `.first()` now leaves an existing
top-level `LIMIT` untouched, but a duplicated clause is still a syntax error in
older releases. The `-t` SQL check catches `LIMIT 1 LIMIT 1` before it runs.

### Missing values: `|| default`, `Map.get`, and null conversions

`null` is forgiving in templates: `null["key"]` is `null`, `null.count` is `0`,
and `null.map { ... }` is an empty list. Many other methods still throw. For a
missing number or map key, be explicit:

```wren
var effects = {"energia": -2}
var turno = effects.get("turno", 0)   // missing key -> 0
var amount = effects.get("energia", 0) + turno

var missing = null
missing.toNum    // 0
missing.toBool   // false
missing["x"]     // null
```

`map.get(key)` returns `null` for a missing key; `map.get(key, default)` returns
the default. A key stored as `null` still returns `null`, not the default.

### `String.count` is code points; indexing is bytes

`"Arpón".count` is `5` (code points), while indexing, `indexOf` and ranges use
byte offsets, and `.bytes.count` is `6`. Do not slice accented text with
`line[0..line.count - 1]`; it drops the last byte of a multibyte character.
Split on a delimiter instead:

```wren
var kv = line.split(":")
var key = kv[0].trim
var value = kv[1..kv.count - 1].join(":").trim
```

### Markdown content files

For content apps (cards, posts, docs), `Markdown.list(dir)` returns the sorted
bare names of the public `.md`/`.markdown` files in a directory, and
`Markdown.meta(file)` reads leading flat front matter as a `String` map:

```wren
for (name in Markdown.list("cards")) {
  var meta = Markdown.meta("cards/%(name)")
  var body = Markdown.file("cards/%(name)")
}
```

`Markdown.file()` returns an `HtmlNode`, so `{{ Markdown.file(...) }}` is raw.
If you convert it to a String (`.toString`, interpolation, `.split`), the safe
marker is lost; mark the piece again with `.raw` before interpolating it.
Private names (`_`/`.`), symlinks and paths outside the app root are refused;
`Markdown.list` is not recursive.

## When the user asks for an API
If they need JSON endpoints, create a separate file (e.g., `api/_route.wren`) and return `Response.json(...)`. Follow the same step‑by‑step approach.

## How to start
When a user says “I want to build X”, immediately enter Phase 1. Never jump to Phase 2 or 3 until the user is happy with the static version.
