#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

info() {
  printf '[host] %s\n' "$1"
}

warn() {
  printf '[host][warning] %s\n' "$1" >&2
}

if ! command -v screen >/dev/null 2>&1; then
  warn "GNU screen is required but not installed. Install it and rerun host.sh."
  exit 1
fi

launch_screen() {
  local session="$1"
  local relative_dir="$2"
  shift 2
  local cmd=("$@")

  if screen -list | grep -q "\.${session}[[:space:]]"; then
    info "Stopping existing $session session"
    screen -S "$session" -X quit || true
  fi

  local quoted
  printf -v quoted '%q ' "${cmd[@]}"
  screen -L -dmS "$session" bash -lc "cd '$ROOT_DIR/$relative_dir' && ${quoted}"
  info "Started $session"
}

if command -v npm >/dev/null 2>&1; then
  launch_screen "web_home" "home" npm start
  launch_screen "recipe_web" "recipe" npm start
  launch_screen "shopping" "shopping" npm start
else
  warn "npm not found; skipping home/recipe/shopping servers"
fi

WIKI_ARCHIVE="$ROOT_DIR/wiki/wikipedia_en_all_maxi_2022-05.zim"
if [ -f "$WIKI_ARCHIVE" ]; then
  if command -v kiwix-serve >/dev/null 2>&1; then
    launch_screen "wiki" "." kiwix-serve --port 8888 "$WIKI_ARCHIVE"
  else
    warn "kiwix-serve not found; install kiwix-tools to host the offline Wikipedia"
  fi
else
  warn "Wikipedia archive missing at $WIKI_ARCHIVE; run build.sh first"
fi

if command -v bundle >/dev/null 2>&1; then
  info "Ensuring OpenStreetMap database migrations are up to date"
  if (cd "$ROOT_DIR/openstreetmap-website" && bundle exec rails db:migrate); then
    launch_screen "openstreetmap" "openstreetmap-website" bundle exec rails server -b 0.0.0.0 -p 3000
  else
    warn "Failed to run database migrations. Ensure PostgreSQL is running before starting the server."
  fi
else
  warn "Bundler not found; skipping OpenStreetMap server start"
fi

info "All requested services have been processed"
