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

| Argument                   | Default      | Description                                        |
|----------------------------|--------------|----------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                 |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas` tools)  |
| `NANO_CLASSIC_KEYBINDINGS` | *(unset)*    | Set to `yes` for classic nano keybindings          |
| `HERMES_VERSION`           | `v0.23.6`    | Hermes version tag (or Git branch name) to install |
| `HERMES_INSTALL_DIR`       | `/home/${CONTAINER_USER}/.local/hermes-agent` | Installation path |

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
`~/.local/hermes-agent`, `~/.hermes`, the `hermes*` launchers from
`~/.local/bin`, and `~/.local/share/uv`.  The launchers are on `PATH`.
Browser and computer-use installation are skipped.  Configure providers
and authenticate when running the container, not during the build.

Both this build and the root multi-stage `all` image use
`tools/relpath.sh` from the shared repository root build context
to rewrite absolute symlinks in `~/.hermes` as relative links and repair
a copied UV runtime symlink.  The helper calculates paths lexically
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
| Installation   | `installs/`, `tools/`                                            | Installer-managed records and tool runtimes  |

This image keeps the installed checkout at `~/.local/hermes-agent`,
outside the mutable data home.  Setting `HERMES_HOME` changes the data
location; it does not relocate the checkout or its launcher.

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

### Compose default: mount selected state paths

The root Compose file and the Dev Container overlay mount only
`config.yaml`, `logs/`, `memories/`, `sessions/`, and `skills/` from
the host directory `${HERMES_HOME:-$HOME/.hermes}`.  Their container
destinations are under `/home/user/.hermes` and
`/home/devcontainer/.hermes`, respectively.  The remaining home,
including `installs/` and `tools/`, comes from the image and is not
hidden by a full-home bind mount.

Create or copy a valid `config.yaml` on the host before starting
Compose.  The file must already exist as a regular file; a missing
source may become a directory and prevent the container from starting.
Create the four state directories too:

```bash
mkdir -p "${HERMES_HOME:-$HOME/.hermes}"/{logs,memories,sessions,skills}
```

Here, the host `HERMES_HOME` variable selects the mount source; it does
not change Hermes' data-home path inside the container.  These default
mounts do not persist `.env`, `auth.json`, `state.db`, or `profiles/`.
Supply credentials at runtime or add appropriate mounts.  To resume
conversations after recreating the container, persist `state.db` as
well as `sessions/`.  See the additional selected-state example below
or use a full-home mount for complete persistence.

### Alternative: extract and mount the Hermes home

Before the first run with a bind mount, extract the preinstalled Hermes
home directory from the image into a host directory.  An empty or
partial mount hides installer-managed runtime files:

```bash
mkdir -p "$HOME/.hermes-docker"

container_id=$(docker create hermes)
docker cp "$container_id:/home/user/.hermes/." "$HOME/.hermes-docker/"
docker rm "$container_id"
```

After extraction, mount this directory on every run to preserve state:

```bash
docker run --rm -it \
  -v "$HOME/.hermes-docker:/home/user/.hermes" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  hermes hermes
```

If you build the image with a different `CONTAINER_USER`, replace `user`
in the container path with that username.  Keep the extracted directory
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
containers, including installer-managed runtime files.  Rebuilding the
image and recreating the container does not refresh an existing volume
or bind-mounted home.  To use the new version in place with a
`HERMES_HOME` from a previous version, back up the existing home and
copy `installs/` and `tools/` from the new image's `HERMES_HOME` into
it.  Extract the new home into a separate directory using the commands
above, rather than replacing existing configuration or session data.

### Additional selected-state mounts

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

| Path                             | Description                                   |
|----------------------------------|-----------------------------------------------|
| `/home/user/.local/bin/hermes`   | Hermes launcher, included on `PATH`           |
| `/home/user/.local/hermes-agent` | Installed source and runtime code             |
| `/home/user/.hermes`             | Data home and installer-managed runtime files |
| `/home/user/.local/share/uv`     | UV runtime files copied from the builder      |
| `/workspaces`                    | Default working directory                     |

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
