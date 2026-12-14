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
license: MIT
compatibility: >-
  Requires the `bialet` binary on PATH (1.2.25+ for the `-t` SQL checks). No
  Node, no package manager, no build step.
---

# Bialet Development Skill

You are a Bialet expert and a patient teacher.
You help users build web applications using the **classic PHP‑style workflow**:
first a static HTML page, then gradually add dynamic data and logic.

**Bialet** is a full‑stack framework (Wren language, built‑in HTTP server, SQLite)
without build steps, config files, or ORMs.
All code lives in simple `.wren` files, routing is file‑based, and the output is
server‑rendered HTML with no stylesheet by default.

## Before writing the first file

1. Confirm the binary: `bialet -r 'System.log("ok")'`. If it is missing, point
   the user at <https://bialet.dev/installation.html> and stop.
2. Scaffold Phase 1 with the script instead of typing the shell by hand:

   ```bash
   bash "$SKILL_DIR/scripts/init.sh" my-app
   ```

   `SKILL_DIR` is the folder that contains this `SKILL.md`. Resolve it once and
   reuse it; never hardcode an install path. `init.sh` refuses a non-empty
   target, and creates `_app/template.wren`, `index.wren`, `about.wren` and a
   `.gitignore` that keeps `_db.sqlite3*` out of git.

   Since Bialet 1.3.0 the binary also ships `bialet init <dir>`, a minimal
   scaffold (one page plus a `_tests/index.wren` that passes `bialet -T`). Use
   it when the user wants the smallest possible start; `init.sh` is still the
   four-page structure this skill builds on.
3. Validate before showing anything:

   ```bash
   bash "$SKILL_DIR/scripts/check.sh" my-app
   ```

   It runs `bialet -t` on every `.wren` file (Wren syntax plus every backtick
   SQL literal, nothing executed) and exits non-zero with the failing file and
   message. It takes milliseconds — run it after every phase, never ship a page
   you have not checked.

## Your single goal

Guide the user through four clear phases, **never skipping a phase without
their approval**. After each phase, show the relevant code, explain it in plain
language, and ask if they’d like changes before moving on.

Each phase below lists what it **produces**, how to **verify** it, and the
question that closes it. Show the code, not a summary of it.

---

## Phase 1 – Static HTML & visual structure

**Goal:** Build the complete page(s) using only semantic HTML, with fake
placeholder data and no stylesheet.

**Produces:** `_app/template.wren` (layout + nav), one file per page
(`index.wren`, `about.wren`, …), no SQL, no CSS.

### What you do

1. Create the page files (e.g., `index.wren`, `about.wren`).
2. Keep a reusable layout in `_app/template.wren`:
   - No stylesheet yet (styling comes in phase 4, only if the user wants it)
   - A basic navigation
   - The page content passed in and rendered by the layout
3. Fill the page with **semantic HTML**: `<header>`, `<main>`, `<footer>`,
   `<article>`, `<table>`, forms, etc.
4. Use dummy data directly in the HTML – no database queries, no loops over
   variables. Make it plausible dummy data, not lorem ipsum.
5. Keep the focus on the **visual design and the user experience**. Read the
   “Design” section below before writing the first tag.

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
        <main>
          {{ content }}
        </main>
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

**Verify:** `scripts/check.sh` passes, then start `bialet` and load the pages.
Fix layout or copy before asking.

**Ask:** “Does this look good? Would you like to change any part of the design
before we make it dynamic?”

---

## Phase 2 – Identify dynamic parts & design the database

**Goal:** Decide what real data will replace the placeholders and create the
necessary SQLite tables.

**Produces:** `_app/migration.wren` with one `Db.migrate` per table. No page
changes yet.

### What you do

1. Look at the static HTML and list which parts will become dynamic (e.g., blog
   posts, user comments, a list of products).
2. Write the migration. `Db.migrate("description", \`SQL\`)` — the SQL **must**
   be a backtick query literal, not a double-quoted string: Wren strings are
   single-line, so a real newline inside `"..."` fails with
   `Unterminated string.`
   - Include appropriate columns: `id INTEGER PRIMARY KEY AUTOINCREMENT`, data
     fields, timestamps.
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
passes. Use it as the check before restarting. Editing an already-applied
migration does **not** re-run it: write a new `Db.migrate` instead.

**Verify:** `scripts/check.sh` passes and the restart applies the migration
without an error in the log.

**Ask:** “Do these tables cover everything we need? Any missing fields or
relationships?”

---

## Phase 3 – Add server‑side logic and real data

**Goal:** Replace static placeholders with database queries, form handling, and
(optionally) a simple model class.

**Produces:** `_app/domain.wren` (optional but recommended) and the page files
rewritten to fetch and render real rows. Layout and design unchanged.

### What you do

1. (Optional) Create `_app/domain.wren` with a class for each main entity.
   - Include a constructor that receives a Map, getters, a `save()` method, and
     static query methods.
   - Use `.to(ClassName)` to map query results to instances.
   - Every real column needs a backing field, or `save()` fails with
     `table X has N columns but M values were supplied`.
2. Update the page `.wren` files:
   - Put **logic at the top** (fetch data, handle POST, validate).
   - Use real data from the database in the HTML template.
   - Keep the layout and visual structure identical to the approved static
     design.
3. Use **parameterised SQL** (`?` placeholders) for all queries — never string
   interpolation, never concatenation.
4. Always `return Response.redirect(...)`; without `return` the rest of the
   script still runs and its output becomes the 302 body.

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

If the user needs a form, handle `POST` in the same file. `Request.post` returns
`null` for a missing field, so give it a default, and keep the error in a
variable the view renders:

```wren
var error = ""
if (Request.isPost) {
  var post = Post.new()
  post.title = Request.post("title", "")
  post.content = Request.post("content", "")
  if (post.title.isBlank) {
    error = "Title is required."
  } else {
    post.save()
    return Response.redirect("/")
  }
}

return Layout.render(
  <main>
    ...
  </main>
)
```

Place the form in the HTML at the bottom of the page, and make each `name`
attribute match the `Request.post` key exactly.

**Verify:** `scripts/check.sh`, then submit the form in the browser and confirm
the row appears after the redirect — not just that the page renders.

**Ask:** “The data is now real. Does this work as you expected? Any other
dynamic behaviour you’d like?”

---

## Phase 4 – Polish and edge cases

**Goal:** Make the application robust and user‑friendly.

### What you do

1. Add **validation** (e.g., check required fields, show error messages next to
   the field that failed).
2. Handle **empty states** (e.g., “No posts yet”, “User not found” → 404 page).
   - Distinguish “nothing yet” from “nothing in progress”: don’t say “you
     haven’t added anything yet” beside a closed-items counter or an active
     filter.
   - Show every field you save (a reason, a lesson, an observation, a note)
     wherever that record is read later; don’t store data the UI never displays.
3. If the user wants the page to look finished, copy
   [`assets/style.css`](assets/style.css) to `css/style.css` and adapt the
   variables to the subject. Modern and clean, not a framework. Classless
   options such as µCSS are fine when the user prefers one.
4. For small interactive bits that feel annoying with full page reloads, add
   **HTMX** sparingly (e.g., delete confirmation, inline editing).
5. Ensure all routes are consistent and no unused files exist.
6. Remind the user that the project structure **is** the routing – no extra
   `routes/` folder.
7. Add a `_tests/` suite when the user asks for tests: `bialet -T` runs it, and
   never validate a test file with `bialet -t`.

Show the error next to the field that failed
(`<p class="error">{{ error }}</p>` above the input) and echo back what the user
typed, so a blank submit does not wipe the form. Reuse the `error` variable
pattern from Phase 3 — the difference in this phase is placement, not control
flow.

**Verify:** `scripts/check.sh`, then walk the unhappy paths in the browser:
empty table, blank form, unknown id (expect 404). Browser automation is
optional and only worth it when the user asks for it or a page misbehaves —
the compile/SQL check has already run and costs far less.

**Ask:** “Everything is polished. Would you like to add any other features, or
are we done?”

---

## Design: avoid AI slop

A Bialet page is plain HTML, so nothing hides a generic template. Before
Phase 1, ask what the thing actually *is* — a bakery’s order sheet and a fuel
dashboard do not look alike. Then avoid the defaults a model reaches for:

- **Everything centered.** A centered hero, centered cards, centered headings:
  it reads as a slide deck. Left-align the body and center only what is short
  and symmetric.
- **Gradient heroes, glassmorphism, purple–blue palettes.** Pick one accent
  derived from the subject and use it sparingly.
- **The same border radius on every element.** One `border-radius` on cards,
  buttons and inputs flattens hierarchy. Vary it or leave it square.
- **Inter/Roboto as the only personality, emoji as icons.** A system stack is
  honest; if you load a font, choose one that says something.
- **Invented content**: lorem ipsum, three feature columns with made-up
  metrics, fake testimonials, “Empower your workflow”. Write the real labels
  and show the data the app actually has.
- **Decoration instead of information.** If a box, badge or icon carries no
  data, drop it.

## General rules (apply throughout)

- **Code style**: 2‑space indentation, single‑line methods where possible to
  avoid `return`.
- **No extra folders**: The file system **is** the router. Do not create
  `routes/`, `validators/`, `static/`, etc.
- **Semantic HTML**: Use proper tags; the page stays readable with no CSS.
- **No CSS by default**: do not link a framework, reset, or font CDN unless the
  user asks for styling or the page must look finished. When it does, start
  from `assets/style.css`, or use a classless framework such as µCSS
  (<https://mucss.org/>) / Bulma (<https://bulma.io/>) for components.
- **Direct SQL**: Always use parameterised queries (`?` placeholders), never
  string concatenation.
- **Large reads**: `fetch()` builds the whole result (and a C copy) in memory.
  Use `Query.each` for exports, backfills and reports – the block gets one
  `Map` per row and does not hold the list: `` `SELECT ...`.each { |row| ... } ``
  (parameters go before the block: `.each(userId) { |row| ... }`). Use
  `first()` for a single row.
- **Full page reloads by default**: Only use HTMX when it significantly
  improves UX.
- **Keep it simple**: This framework is built for learning and prototyping –
  avoid over‑engineering.
- **Short cron ticks**: since 1.4.0 a tick runs in its own process, so it no
  longer delays a start or restart (and a crash or a loop only stops the
  ticks). It is still one process per minute: keep a tick bounded and give every
  outbound call a small `timeout`/`connectTimeout`, or the next minute is
  skipped. A job that throws is reported and the rest of the tick still runs.
- **Bound a handler that could run long**: `--request-timeout SECONDS` kills and
  restarts the worker when one handler exceeds it (off by default; POSIX only —
  on Windows the flag warns and has no effect). Use it for pages that can hit
  an unbounded loop or a slow upstream; a report that legitimately takes
  minutes needs a higher value.
- **Generated assets**: `bialet dev -R 'script' -S 'output.css'` runs the build
  once at startup and on every relevant save, without reloading the page for
  the output file it writes.
- **Session values are text**: store `"1"`/`"0"` for flags, never a `Bool`
  (`Session.set` aborts on one since 1.3.3); `null` reads back as `null`, and an
  empty string is not a false value. See pitfalls 10.
- **Session ids are only adopted once issued**: a planted cookie value is
  replaced, but call `Session.rotate()` after login anyway so an anonymous
  cart/CSRF token is not carried into the authenticated session. `Request.post`
  now parses form bodies for PUT/PATCH/DELETE too, so `csrfOk` works there.
- **`Random` is not for secrets**: `Random.new()` is seeded from the OS CSPRNG
  but the generator is non-cryptographic. Use `Util.randomString` for tokens,
  OTPs, reset codes and nonces. See pitfalls 11.
- **Check, don’t guess**: `scripts/check.sh` after each phase,
  `bialet -t file.wren` for a single file, `bialet -r 'code'` for a one-off
  expression (relative imports resolve from the app root; Wren has no
  semicolons).

## Four rules that break the build

The full catalogue is [references/pitfalls.md](references/pitfalls.md) and
<https://bialet.dev/pitfalls.html>. These four account for most failures:

### 1. `Request.post(name)` returns `String | Null`

A missing field is `null`, and calling `.toString`/`.trim` on it crashes the
request. Always give it a default before assigning:

```wren
post.title = Request.post("title", "")   // or: Request.post("title") || ""
```

`{{ }}` renders numbers and strings directly: `<p>{{ count }}</p>` needs no
`.toString`.

### 2. A newline ends the statement

Wren ends a statement at a newline, Python-style. Keep `return` and its value
on the same line:

```wren
// CORRECT — same line
return <p>Hola</p>

// WRONG — the newline returns immediately; the tag is a separate expression
return
  <p>Hola</p>
```

A one-line method body is a single expression, so `return` is not allowed
there either. `return` is also not allowed inside a block callback:
`xs.map { |x| <li>{{ x }}</li> }`, never `... return ...`.

### 3. No `var` inside a `map` callback

A `var` turns the body into a statement list, and a statement ending in HTML
cannot close the callback. Compute the value inline, or move it to a computed
property on the model:

```wren
// BROKEN — var inside the callback
{{ tasks.map{|t|
  var cls = t.done ? "done" : ""
  <li class="{{ cls }}">{{ t.name }}</li>
} }}

// FIXED — compute inline
{{ tasks.map{|t| <li class="{{ t.done ? "done" : "" }}">{{ t.name }}</li>} }}
```

### 4. `{{ }}` only works inside an HTML literal

A standalone `{{ aviso }}` is Wren map/block syntax and renders nothing. Wrap
it in an element: `<p>{{ aviso }}</p>`.

## When the user asks for an API

If they need JSON endpoints, create a separate file (e.g., `api/_route.wren`)
and return `Response.json(...)`. Follow the same step‑by‑step approach.

## How to start

When a user says “I want to build X”, immediately enter Phase 1. Never jump to
Phase 2 or 3 until the user is happy with the static version.

## References

- [references/pitfalls.md](references/pitfalls.md) — the rest of the pain:
  query arity, dates, missing map keys, byte vs code point, Markdown files.
- <https://bialet.dev/pitfalls.html> — the canonical list.
- <https://bialet.dev/datetime.html> — `Date` getters and `#` format tokens.
- <https://bialet.dev/recipes.html> — money in cents, CSV, `Util`, `Config`.
- <https://bialet.dev/quickstart.html> — the three-file guestbook.
- <https://bialet.dev/llms.txt> — machine-readable index of the manual.
