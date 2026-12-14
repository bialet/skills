# Bialet Pitfalls Reference

Load this when a template fails to compile, a value renders as `null`, or a
query behaves oddly. The canonical list with the same material lives at
<https://bialet.dev/pitfalls.html>; this file is the subset that bites while
building pages, models and migrations.

Validate a template file with `bialet -t index.wren` before loading it (pass
the app root as a second argument when the file imports app modules:
`bialet -t index.wren /my/app`). On 1.2.25 and later, `-t` also parses every
backtick SQL literal with SQLite, so it catches a typo or a duplicated `LIMIT`
without executing anything. It compiles local imports but does not run
migrations, imports or top-level code.

The four failures common enough to belong in the main skill are in `SKILL.md`:
`Request.post` null, `return` and newlines, `var` inside a `map` callback, and
`{{ }}` outside an HTML literal. Everything else is here.

## 1. Any tag may nest any other tag, including its own name

On Bialet 1.2.17 and later, this is valid as long as every level is balanced:

```wren
var block = <div class="outer"><div class="inner">works</div></div>
```

A missing close tag, or one close tag too many, is a compile error. A close
tag whose name does not match is not validated; it only fails when it leaves
the outermost tag short. On 1.2.16 and earlier an inner copy of the same tag
was rejected, so older projects use a different element for the child.

## 2. A block body starting with code returns `null`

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

## 3. `{{ }}` inside HTML attributes works

Ternaries in an attribute are valid; pre-compute the string when the
expression is hard to read:

```wren
<a class="{{ active ? "tab active" : "tab" }}">Link</a>

var tabClass = active ? "tab active" : "tab"
<a class="{{ tabClass }}">Link</a>
```

## 4. Dates: `.format()`, `.hh`/`.mi`, or `.hours`/`.minutes`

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

## 5. Query methods take at most seven positional arguments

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

## 6. Missing values: `|| default`, `Map.get`, and null conversions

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

## 7. `String.count` is code points; indexing is bytes

`"Arpón".count` is `5` (code points), while indexing, `indexOf` and ranges use
byte offsets, and `.bytes.count` is `6`. Do not slice accented text with
`line[0..line.count - 1]`; it drops the last byte of a multibyte character.
Split on a delimiter instead:

```wren
var kv = line.split(":")
var key = kv[0].trim
var value = kv[1..kv.count - 1].join(":").trim
```

## 8. Markdown content files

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

## 9. A cron tick delays a start or a restart

`_app/cron.wren` runs in the supervisor process, on the same lock `fork()`
takes, and the whole file runs once on every start. A tick that blocks — an
`Http` call to an unresponsive host, a long loop over rows — keeps the server
from starting (and from replacing a crashed worker) for as long as it runs. The
port listens the whole time, so it looks like a slow boot rather than a crash.
On Bialet 1.2.30 and later a wait over 100 ms is logged as
`fork delayed <N>ms by a background run`.

Do one bounded unit of work per tick and give every outbound call a small
timeout:

```wren
Cron.every(1) { |d|
  for (domain in Domain.pending(5)) {
    Http.get("https://%(domain.name)/.well-known/ai",
             {"timeout": 3000, "connectTimeout": 1000})
    domain.markChecked()
  }
}
```

## 10. Session values are text, not typed values

`Session.set` stores text. `null` becomes SQL NULL and reads back as `null`; a
`Bool` aborts with `Session.set stores text; use "1"/"0" for a flag` (1.3.3).
Store `"1"`/`"0"` and compare explicitly, because `""` and `"0"` are both
truthy in Wren:

```wren
Session.set("admin", user["admin"] == 1 ? "1" : "0")
var isAdmin = Session.get("admin") == "1"
```

## 11. `Random` is not a token source

`Random.new()` takes its seed from the OS CSPRNG (1.3.3), but WELL512a is a
non-cryptographic generator and its output is predictable from observed values.
Use it for dice, sampling and tests only. For session ids, CSRF tokens, OTPs,
password-reset codes or nonces use `Util.randomString(n)`, which is
CSPRNG-backed.

## 12. `Date` constructors validate their fields

Since 1.3.3, `Date.new(...)` and `Date.fromString(...)` reject a non-numeric,
NaN or infinite field, and a year outside 1–9999, month 1–12, day 1–31, hours
0–23, minutes 0–59, seconds 0–60. Catch the abort if the value comes from a
form and show a validation message. `weekOfYear` and `format("#V")` return `0`
/ `"00"` for a date the platform C library cannot represent; `0` is not a real
week, so treat it as out of range.

## 13. `Http` owns the framing headers

Since 1.3.3, `Http.get/post/put/...` rejects a caller header named `Host`,
`Content-Length`, `Transfer-Encoding`, `Connection`, `Keep-Alive`, `Upgrade`,
`TE`, `Trailer` or `Proxy-Connection`; the call returns `null` and sets
`Http.error`/`Http.errorMessage`. Pass only application headers, and do not
forward a whole request header map if it may contain those names.

## 14. The parameter count must match the placeholders

Since 1.4.5, a query whose argument count differs from its `?` count is an
error instead of binding nothing. A missing argument used to leave the
placeholder NULL (so `UPDATE t SET a = ?` with no arguments blanked the column
on every row); an extra one was ignored. Count them, or pass a List:

```wren
var id = `INSERT INTO posts (title) VALUES (?)`.query(title)   // one `?`, one value
var rows = `SELECT * FROM posts WHERE a = ? OR b = ?`.fetch([a, b])
```

`save()` on a class instance needs a field for **every** column, because field
order is the only column mapping it has. Since 1.4.6 a missing field aborts
with the counts instead of writing the values into the wrong columns.

## 15. `Http` response bodies are exact

Since 1.4.5 a response body is returned byte for byte: no `trim()`. An API that
ends with a newline includes it, and a body may contain NUL bytes. `Http`
buffers at most 32 MiB of body and 64 KiB of headers per call; a larger
response is a transport error. The method must be an HTTP token, so never pass
a request-supplied string as the method.
