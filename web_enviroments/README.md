# Web Environments - Quick Start Guide

This guide explains how to set up and launch the local web environments that power Embodied Web Agent tasks without relying on Docker.

## Prerequisites

Install and configure the following tools before running the scripts in this directory:

- **Bash:** Used to execute the helper scripts (`build.sh`, `host.sh`).
- **Node.js 18+ and npm:** Required for the `home`, `recipe`, and `shopping` React applications.
- **Yarn:** Front-end dependency manager used by the OpenStreetMap Rails app.
- **Ruby (with Bundler):** Needed to install gems and run the `openstreetmap-website` Rails server.
- **PostgreSQL:** The OpenStreetMap site stores data in PostgreSQL. Ensure the server is running and your user has permission to create databases.
- **Osmosis:** Command-line tool used to import the `new-york-latest.osm.pbf` extract into PostgreSQL.
- **kiwix-serve (kiwix-tools):** Hosts the offline Wikipedia archive (`wikipedia_en_all_maxi_2022-05.zim`).
- **wget:** Used by the setup script to fetch large archives.
- **GNU screen:** Runs each service in its own detachable session.

> Tip: On macOS you can install most prerequisites with Homebrew (`brew install node yarn ruby postgres osmosis kiwix-tools wget screen`). Linux distributions provide equivalent packages via their package managers.

## Setup Instructions

Follow these steps to get the environments up and running:

### 1. Initial Setup: Download Resources and Install Dependencies

This one-time step downloads required datasets and installs project dependencies. Run it after adjusting the OpenStreetMap database credentials if necessary.

```bash
# Optional: override the database connection used by Osmosis
# OSM_DB_HOST=localhost OSM_DB_NAME=openstreetmap OSM_DB_USER=$USER OSM_DB_PASSWORD=... 
bash build.sh
```

The script will:

- Download the offline Wikipedia archive to `wiki/` if it's missing.
- Install npm packages for the `home`, `recipe`, and `shopping` apps.
- Copy default configuration files for `openstreetmap-website` (edit `config/database.yml` if your PostgreSQL setup differs).
- Install Ruby gems and Yarn dependencies for the Rails app.
- Prepare the PostgreSQL database (`bundle exec rails db:prepare`).
- Download the New York OSM extract and import it with Osmosis (skipped if the import marker `tmp/.osm_imported` exists).

Ensure PostgreSQL is running and accessible before executing the script. If the database setup fails, resolve the issue (credentials, permissions, server availability) and rerun `bash build.sh`.

### 2. Host All Websites

After the initial setup, start all services in detached `screen` sessions:

```bash
bash host.sh
```

This command launches:

- React development servers for the `home`, `recipe`, and `shopping` environments.
- `kiwix-serve` on port `8888` to expose the offline Wikipedia.
- The OpenStreetMap Rails server on port `3000` (after running pending migrations).

Use `screen -ls` to list sessions and `screen -S <name> -X quit` to stop an individual service. The script prints warnings if a prerequisite command is missing or if datasets have not been downloaded yet.

You're now ready to connect agents to the locally hosted web environments.
