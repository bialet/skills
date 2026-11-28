#!/usr/bin/env bash
# Scaffold the Phase 1 skeleton of a Bialet app: a layout, two static pages and
# a .gitignore. No database, no stylesheet, no logic.
#
#   bash scripts/init.sh <app-dir>
#
# Refuses to write into a directory that already has files. Exits 0 and prints
# what to do next.

set -euo pipefail

usage() {
  echo "usage: bash scripts/init.sh <app-dir>" >&2
  exit 2
}

[ $# -eq 1 ] || usage
dir=${1%/}
[ -n "$dir" ] || usage

if ! command -v bialet >/dev/null 2>&1; then
  echo "bialet is not on PATH. Install it first: https://bialet.dev/installation.html" >&2
  exit 1
fi

if [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
  echo "$dir already exists and is not empty; refusing to overwrite it." >&2
  exit 1
fi

mkdir -p "$dir/_app"

cat >"$dir/_app/template.wren" <<'WREN'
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
WREN

cat >"$dir/index.wren" <<'WREN'
import "_app/template" for Layout

return Layout.render(
  <main>
    <h1>My App</h1>
    <p>Placeholder content. Nothing here is real yet.</p>
    <article>
      <h2>First item</h2>
      <p>Static sample data, written by hand, replaced in Phase 3.</p>
    </article>
  </main>
)
WREN

cat >"$dir/about.wren" <<'WREN'
import "_app/template" for Layout

return Layout.render(
  <main>
    <h1>About</h1>
    <p>What this app is for, in two or three sentences.</p>
  </main>,
  "About · My App"
)
WREN

cat >"$dir/.gitignore" <<'GITIGNORE'
_db.sqlite3*
GITIGNORE

cat <<NEXT
Created $dir:
  _app/template.wren   layout + nav (no stylesheet)
  index.wren           /
  about.wren           /about
  .gitignore           ignores _db.sqlite3*

Next:
  bash scripts/check.sh $dir     # syntax + SQL check, nothing executed
  bialet -p 7001 $dir            # then open http://127.0.0.1:7001/
NEXT
