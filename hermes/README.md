# Hermes Agent container

Debian-based image with [Hermes
Agent](https://hermes-agent.nousresearch.com/) (Nous Research's terminal
AI agent) preinstalled, plus common editor and search tools (`git`,
`ripgrep`, `fd`, `vim`, `nano`, etc.).  Runtime packages also include
`bubblewrap`, `ca-certificates`, `curl`, `libatomic1`, and `procps`.
The Debian `ffmpeg` package is installed only in the builder; optional
tool runtimes are managed by the Hermes installer rather than copied
from the builder's system packages.

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t hermes -f Dockerfile ..
```

From the repository root:

```bash
docker build -t hermes -f hermes/Dockerfile .
```

### Build arguments

| Argument                   | Default                                       | Description                                        |
|----------------------------|-----------------------------------------------|----------------------------------------------------|
| `CONTAINER_USER`           | `user`                                        | Non-root user created in the image                 |
| `ENVIRONMENT`              | `production`                                  | `production` or `development` (adds `doas` tools)  |
| `NANO_CLASSIC_KEYBINDINGS` | *(unset)*                                     | Set to `yes` for classic nano keybindings          |
| `HERMES_VERSION`           | `v1.0.8`                                      | Hermes version tag (or Git branch name) to install |
| `HERMES_INSTALL_DIR`       | `/home/${CONTAINER_USER}/.local/hermes-agent` | Installation path                                  |

Examples (from this directory):

```bash
# Development image (extra packages and authenticated doas)
docker build -t hermes:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..

# Use a different container username
docker build -t hermes:custom -f Dockerfile \
  --build-arg CONTAINER_USER=developer ..
```

The Dockerfile runs the official installer with
`--skip-setup --skip-browser --skip-computer-use --non-interactive`
as `CONTAINER_USER`, not root.  The final image keeps
the checkout at `~/.local/hermes-agent` and UV runtime files at
`~/.local/share/uv`.  Installer-managed `installs/` and `tools/` live
under `~/.local/share/hermes/`, with the original `hermes*` launchers
under `~/.local/share/hermes/launchers/`.  Wrappers in `~/.local/bin`
are on `PATH` and execute those original launchers.
Browser and computer-use installation are skipped.  Configure providers
and authenticate when running the container, not during the build.

Both this build and the root multi-stage `all` image use
`hermes/relocate.sh` with `tools/relpath.sh` from the shared repository
root build context.  They rewrite runtime links safely after relocation,
handling absolute and relative original targets, directory symlinks,
and paths containing spaces.  The build also repairs a copied UV
runtime symlink.  The relative-path helper calculates paths lexically
without requiring targets to exist or resolving symlinks.

Set `NANO_CLASSIC_KEYBINDINGS=yes` to write classic nano keybindings
to the container user's `~/.nanorc`.

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

Interactive terminal chat (TTY required):

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  hermes hermes
```

Single query:

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  hermes hermes chat -q "Summarize this repository"
```

You can pass the API key for the provider you use, or configure a
provider interactively inside the container with `hermes setup` /
`hermes model`.  For example, replace `OPENAI_API_KEY` with
`ANTHROPIC_API_KEY`, `OPENROUTER_API_KEY`, `GEMINI_API_KEY`, or another
provider-specific credential supported by Hermes.

---

## What lives in `~/.hermes`

Hermes stores configuration, credentials, sessions, skills, and other
runtime data under `HERMES_HOME` (default `~/.hermes`).  When the image
runs as its default user, this is `/home/user/.hermes`; set
`HERMES_HOME` to use a different location.

| Kind           | Paths                                                            | Purpose                                      |
|----------------|------------------------------------------------------------------|----------------------------------------------|
| Configuration  | `config.yaml`, `.env`                                            | Settings in `config.yaml`; secrets in `.env` |
| Authentication | `auth.json`                                                      | OAuth tokens and credential pools            |
| Sessions       | `state.db`, `sessions/`                                          | Session history, FTS index, gateway records  |
| User content   | `skills/`, `skins/`, `desktop-plugins/`, `tui-widgets/`, `pets/` | Extensions, themes, widgets, and mascots     |
| Memory         | `memories/`                                                      | Persistent agent memory                      |
| Diagnostics    | `logs/`                                                          | Gateway and error logs                       |
| Installation   | `installs/`, `tools/`                                            | Links to image-owned records and runtimes    |

This image keeps the installed checkout at `~/.local/hermes-agent`,
outside the mutable data home, and the runtime assets under
`~/.local/share/hermes/{installs,tools}`.  Before launching Hermes, each
wrapper restores missing `installs` and `tools` symlinks in the image
user's `~/.hermes`.  An empty full-home mount therefore works without
copying runtime directories into it.

The wrapper anchors the image user's home and runtime assets from its
own installed path.  Setting `HERMES_HOME` selects the data location;
it does not relocate the checkout, runtime assets, or launchers.  The
wrapper also restores runtime links in that effective data root.
Named profiles use the parent home's runtime links rather than storing
separate copies of the installation.

Existing absolute or relative symlinks to the correct runtime assets
are accepted.  Real directories or files, foreign symlinks, and dangling
links at `~/.hermes/installs` or `~/.hermes/tools` are not overwritten.
Instead, launch fails with a message to back up and move the conflicting
runtime entries aside.  The wrapper does not change configuration,
credentials, or session state.

`state.db` is the canonical SQLite session store.  Gateway routing
indexes, request dumps, and JSONL transcripts may also be written below
`~/.hermes/sessions/`.

Profiles are isolated below `~/.hermes/profiles/<name>/`.
When a profile or custom `HERMES_HOME` is in use, persist that effective
home instead of assuming the default path.

---

## Persistence beyond the container

Without a volume, Hermes configuration, credentials, sessions, memory,
and user-installed skills are lost on container exit.

### Compose default: mount the whole Hermes home

The root Compose file and the Dev Container overlay mount the whole
host directory `${HERMES_HOME:-$HOME/.hermes}` at
`/home/user/.hermes` and `/home/devcontainer/.hermes`, respectively.
The overlay masks the whole inherited `/home/user/.hermes` mount with
`/dev/null`.  Configuration, `.env`, `auth.json`, `state.db`,
`sessions/`, skills, memories, logs, and `profiles/` are all persisted.

Create the host directory before starting Compose.  An empty directory
is supported; no pre-existing regular `config.yaml` file is required:

```bash
mkdir -p "${HERMES_HOME:-$HOME/.hermes}"
```

Here, the host `HERMES_HOME` variable selects the mount source; it does
not change Hermes' data-home path inside the container.  The wrappers
restore runtime links hidden by the mount, pointing to assets outside
it.  Existing homes with conflicting runtime entries need the migration
described below before launch.

### Direct run: mount a host directory

No extraction from the image is needed.  Start with an empty directory
or reuse an existing data home after checking its runtime entries:

```bash
mkdir -p "$HOME/.hermes-docker"

docker run --rm -it \
  -v "$HOME/.hermes-docker:/home/user/.hermes" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  hermes hermes
```

If you build the image with a different `CONTAINER_USER`, replace `user`
in the container path with that username.  Keep the mounted directory
private because it may contain credentials and conversation history.

### Alternative: use a named volume

```bash
docker run --rm -it \
  -v hermes-home:/home/user/.hermes \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  hermes hermes
```

The named volume is initialised on first use and persists state across
containers.  Its initial image state includes relative runtime links,
not copies of the relocated runtime directories.  Existing named
volumes with runtime directories need the same migration as bind mounts.

### Upgrades and existing homes

Rebuilding the image and recreating the container refreshes the
checkout, UV runtime, launchers, and relocated runtime assets outside
the mounted home.  Do not copy `installs/` or `tools/` from an image
into the mounted home; the wrappers link to the image's current assets
instead.

Before reusing an older bind-mounted home or named volume, back it up.
If its `installs` or `tools` entry is a real directory or file, or a
foreign or dangling symlink, move that entry aside to a backup location
outside the mounted home.  Retry the launcher to create the missing
runtime links.  Correct absolute or relative links can remain in place.
Apply this migration to named volumes too, using a temporary container
to access them if needed.  Leave configuration, credentials, profiles,
and session data intact.

### Alternative: selected-state mounts

Keep the image-owned installation and persist selected state paths.
Use an existing Hermes home at `$HOME/.hermes-docker` with `.env`,
`config.yaml`, and `state.db` already initialised.  Missing file sources
passed with `-v` become directories and break these mounts:

```bash
mkdir -p "$HOME/.hermes-docker"/{profiles,sessions,skills,logs}

docker run --rm -it \
  -v "$HOME/.hermes-docker/.env:/home/user/.hermes/.env" \
  -v "$HOME/.hermes-docker/config.yaml:/home/user/.hermes/config.yaml" \
  -v "$HOME/.hermes-docker/state.db:/home/user/.hermes/state.db" \
  -v "$HOME/.hermes-docker/sessions:/home/user/.hermes/sessions" \
  -v "$HOME/.hermes-docker/profiles:/home/user/.hermes/profiles" \
  -v "$HOME/.hermes-docker/skills:/home/user/.hermes/skills" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  hermes hermes
```

Add `auth.json`, `memories/`, `skins/`, `desktop-plugins/`, or other
paths as needed.  Mounting the whole home is less error-prone and also
preserves newly added Hermes state directories.

### Notice: secrets and profiles

Store API keys and OAuth credentials in `.env` or `auth.json` as
appropriate, and non-secret settings in `config.yaml`.  Do not commit
the mounted home.  For named profiles, mount the parent home to retain
`profiles/<name>/`.

### Notice: session keys use the container working directory

Sessions can be associated with the absolute working directory inside
the container.  For reliable resume behaviour across runs:

- Use a stable `-w` path such as `/workspaces/project`.
- Mount each project at the same container path on every run.
- Persist `state.db` and the `sessions/` directory together.

### What to persist (minimum vs full)

| Goal                  | Persist at least                              |
|-----------------------|-----------------------------------------------|
| Resume conversations  | `state.db` and `sessions/`                    |
| Stay logged in        | `auth.json` or provider `.env` credentials    |
| Keep settings         | `config.yaml`                                 |
| Keep profiles         | `profiles/`                                   |
| Preserve custom tools | `skills/`, `desktop-plugins/`, `tui-widgets/` |
| Full Hermes state     | Entire `HERMES_HOME`                          |

---

## Image layout (reference)

| Path                                       | Description                                  |
|--------------------------------------------|----------------------------------------------|
| `/home/user/.local/bin/hermes*`            | Wrappers restoring runtime links, on `PATH`  |
| `/home/user/.local/hermes-agent`           | Installed source and runtime code            |
| `/home/user/.hermes`                       | Data home with links to image-owned runtimes |
| `/home/user/.local/share/hermes/installs`  | Installer-managed installation records       |
| `/home/user/.local/share/hermes/tools`     | Installer-managed tool runtimes              |
| `/home/user/.local/share/hermes/launchers` | Original `hermes*` launchers                 |
| `/home/user/.local/share/uv`               | UV runtime files copied from the builder     |
| `/workspaces`                              | Default working directory                    |

Replace `user` with the selected `CONTAINER_USER` for custom builds.

---

## Related

The root `Dockerfile` includes Hermes in its `PROVIDER=all` image:

```bash
docker build -t agents:all --build-arg PROVIDER=all .
```

There is no root `hermes` runtime stage, so `PROVIDER=hermes` is not
supported.  Use this directory's standalone Dockerfile for a Hermes-only
image.
