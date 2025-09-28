#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

info() {
  printf '[build] %s\n' "$1"
}

warn() {
  printf '[build][warning] %s\n' "$1" >&2
}

WIKI_DIR="$ROOT_DIR/wiki"
WIKI_ARCHIVE="wikipedia_en_all_maxi_2022-05.zim"
WIKI_URL="http://metis.lti.cs.cmu.edu/webarena-images/${WIKI_ARCHIVE}"

mkdir -p "$WIKI_DIR"
if [ ! -f "$WIKI_DIR/$WIKI_ARCHIVE" ]; then
  info "Downloading Wikipedia archive (this may take a while)"
  wget -O "$WIKI_DIR/$WIKI_ARCHIVE" "$WIKI_URL"
else
  info "Wikipedia archive already present, skipping download"
fi

if command -v npm >/dev/null 2>&1; then
  for app in home recipe shopping; do
    info "Installing npm dependencies for $app"
    (cd "$ROOT_DIR/$app" && npm install)
  done
else
  warn "npm not found; skipping installation for home/recipe/shopping"
fi

OSM_DIR="$ROOT_DIR/openstreetmap-website"
if [ ! -d "$OSM_DIR" ]; then
  warn "OpenStreetMap project not found; skipping its setup"
  exit 0
fi

info "Preparing OpenStreetMap website configuration"
(cd "$OSM_DIR" && cp -n config/example.storage.yml config/storage.yml)
if [ ! -f "$OSM_DIR/config/database.yml" ]; then
  (cd "$OSM_DIR" && cp config/example.database.yml config/database.yml)
  warn "Created config/database.yml from example. Adjust credentials if needed."
fi
(cd "$OSM_DIR" && touch config/settings.local.yml)

if command -v bundle >/dev/null 2>&1; then
  info "Installing Ruby gems"
  (cd "$OSM_DIR" && bundle config set --local path 'vendor/bundle')
  (cd "$OSM_DIR" && bundle install)
else
  warn "Bundler not found; skipping Ruby gem installation. Install bundler to continue."
fi

if command -v yarn >/dev/null 2>&1; then
  info "Installing front-end dependencies for OpenStreetMap"
  (cd "$OSM_DIR" && yarn install)
else
  warn "yarn not found; skipping front-end dependency installation"
fi

DB_READY=0
if command -v bundle >/dev/null 2>&1; then
  info "Preparing OpenStreetMap database"
  if (cd "$OSM_DIR" && bundle exec rails db:prepare); then
    DB_READY=1
  else
    warn "Failed to prepare the database. Ensure PostgreSQL is running and accessible."
  fi
else
  warn "Skipping database preparation because bundler is unavailable"
fi

OSM_PBF="$OSM_DIR/new-york-latest.osm.pbf"
OSM_URL="https://download.geofabrik.de/north-america/us/new-york-latest.osm.pbf"
if [ ! -f "$OSM_PBF" ]; then
  info "Downloading New York OpenStreetMap extract"
  wget -O "$OSM_PBF" "$OSM_URL"
else
  info "OpenStreetMap extract already present, skipping download"
fi

if [ "$DB_READY" -eq 1 ]; then
  if command -v osmosis >/dev/null 2>&1; then
    info "Importing OpenStreetMap extract into the database"
    OSM_DB_HOST="${OSM_DB_HOST:-localhost}"
    OSM_DB_NAME="${OSM_DB_NAME:-openstreetmap}"
    OSM_DB_USER="${OSM_DB_USER:-$(whoami)}"
    OSM_DB_PASSWORD="${OSM_DB_PASSWORD:-}"
    PASSWORD_ARG=""
    if [ -n "$OSM_DB_PASSWORD" ]; then
      PASSWORD_ARG="password=\"$OSM_DB_PASSWORD\""
    fi
    (\
      cd "$OSM_DIR" && \
      mkdir -p tmp && \
      if [ ! -f tmp/.osm_imported ]; then \
        osmosis \
          --verbose \
          --read-pbf "${OSM_PBF}" \
          --log-progress \
          --write-apidb host="${OSM_DB_HOST}" database="${OSM_DB_NAME}" user="${OSM_DB_USER}" ${PASSWORD_ARG} validateSchemaVersion="no" && \
        touch tmp/.osm_imported; \
      else \
        info "Database import marker found; skipping Osmosis import"; \
      fi)
  else
    warn "Osmosis not installed; skipping OpenStreetMap data import"
  fi
else
  warn "Skipping OpenStreetMap data import because database is not ready"
fi

info "Build script completed"
