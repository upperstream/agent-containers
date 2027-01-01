# Grok Build 2 container

Debian-based image with [Grok Build 2](https://docs.grok.com/build/whats-new)
(the unified terminal CLI installed from
[`x.ai/cli/unified/install.sh`](https://x.ai/cli/unified/install.sh)),
plus editor and search tools (`git`, `ripgrep`, `fd`, `vim`, `nano`, etc.).
The install bundle lives under `/home/user/.local/share/grok2`.  User
state lives in `/home/user/.grok2` (`GROK_HOME`).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

Commands on `PATH` are `grok2`, `cursor-agent2`, and `gork2`, with
`grok` and `gork` as aliases.  On the unified feed, `grok2 --version`
reports a `2.x` release.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t grok2 -f Dockerfile ..
```

From the repository root:

```bash
docker build -t grok2 -f grok2/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                                      |
|----------------------------|--------------|------------------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                               |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling)         |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                        |
| `GROK2_VERSION`            | `2.0.25`     | Pin a unified-feed version (`X.Y.Z`); unset uses the feed latest |
| `GROK2_CHANNEL`            | (unset)      | `stable` or `alpha` (maps to the unified or unified-alpha feed)  |

Examples (from this directory):

```bash
# Development image (extra packages and authenticated doas)
docker build -t grok2:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..

# Pin a specific unified release
docker build -t grok2:2.0.25 -f Dockerfile \
  --build-arg GROK2_VERSION=2.0.25 ..

# Alpha feed
docker build -t grok2:alpha -f Dockerfile \
  --build-arg GROK2_CHANNEL=alpha ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

Interactive TUI (TTY required):

```bash
docker run --rm -it \
  -v "$HOME/grok2_home:/home/user/.grok2" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e XAI_API_KEY \
  grok2 grok2
```

Headless / one-shot:

```bash
docker run --rm -it \
  -v "$HOME/grok2_home:/home/user/.grok2" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e XAI_API_KEY \
  grok2 grok2 -p "Summarize this repository"
```

Use `cursor-agent2` for the same unified agent host interface without
the Grok TUI entrypoint naming.

Authenticate with `XAI_API_KEY` or browser/device login to save
credentials in `~/.grok2/auth.json` (see persistence below).

---

## What lives in `~/.grok2`

Grok Build 2’s default `GROK_HOME` is `~/.grok`.  This image sets
`GROK_HOME` to `~/.grok2` and splits that tree:

| Kind               | Location                                                              | Purpose                                                    |
|--------------------|-----------------------------------------------------------------------|------------------------------------------------------------|
| **Install assets** | `~/.local/share/grok2` (`bin/`, `docs/`, `downloads/`)                | Binary and bundled docs; refreshed when you rebuild        |
| **Mutable state**  | `~/.grok2` (`config.toml`, `auth.json`, `sessions/`, `memory/`, logs) | Auth, settings, conversation history, cross-session memory |

The image’s `~/.grok2` contains dangling-from-the-host, valid-in-the-
container symlinks:

```text
~/.grok2/bin        -> ~/.local/share/grok2/bin
~/.grok2/docs       -> ~/.local/share/grok2/docs
~/.grok2/downloads  -> ~/.local/share/grok2/downloads
```

`bin/grok`, `bin/agent`, and `bin/gork` are symlinks to `agent-host`,
which points at `downloads/agent-host-<version>-<platform>`.

`/usr/local/bin/grok2`, `/usr/local/bin/cursor-agent2`, and
`/usr/local/bin/gork2` point at those binaries through `~/.grok2/bin`.
Override the home directory with `GROK_HOME` if needed.

Sessions use the same cwd-encoded layout as the legacy CLI:

```text
~/.grok2/sessions/<url-encoded-cwd>/<session-id>/
```

---

## Persistence beyond the container

Bind-mount a host directory to `/home/user/.grok2`.  Prepare it with the
same three symlinks, which dangle on the host but resolve in the
container.  The repository’s Compose files use
`${GROK2_HOME:-$HOME/grok2_home}` for this path (legacy Grok Build 1.x
continues to use `${GROK_HOME:-$HOME/grok_home}` on `~/.grok`).

```bash
mkdir -p "$HOME/grok2_home"
ln -s ../.local/share/grok2/bin \
    "$HOME/grok2_home/bin"
ln -s ../.local/share/grok2/docs \
    "$HOME/grok2_home/docs"
ln -s ../.local/share/grok2/downloads \
    "$HOME/grok2_home/downloads"
```

Substitute `user` if you set `CONTAINER_USER`.  Grok creates or updates
`config.toml`, `auth.json`, `sessions/`, and other state on the volume.
The `/settings` command can save because `config.toml` is a real file
in the mount.

Do not bind-mount an empty host directory over `~/.grok2`.  Without
those three symlinks, `~/.grok2/bin` and `docs/` do not resolve.

Online updates (`grok2 update` and the auto-updater) write to the
container’s install bundle and are discarded on exit.  Update by
rebuilding with `GROK2_VERSION`; host-volume sessions and settings
survive.

Select the unified feed in `config.toml` (the installer sets
`channel = "unified"` or `"unified-alpha"`).  See the upstream
[install overview](https://docs.grok.com/build/overview) for sign-in
options (`grok2 login --device-auth` on SSH, and so on).

### Notice: session keys use container working directory

Sessions are grouped by the encoded absolute cwd inside the container
(for example `/workspaces/project`), not by the host path.

For reliable `/resume` across container runs:

- Use a stable `-w` / `WORKDIR` path (this image defaults to
  `/workspaces`).
- Prefer a consistent project mountpoint such as `/workspaces/project`.

---

## Image layout (reference)

| Path                            | Description                                                |
|---------------------------------|------------------------------------------------------------|
| `/home/user/.local/share/grok2` | Install bundle (`bin`, `docs`, `downloads`)                |
| `/home/user/.grok2`             | User home; three install dirs are symlinks into the bundle |
| `/usr/local/bin/grok2`          | Symlink to `~/.grok2/bin/grok`                             |
| `/usr/local/bin/cursor-agent2`  | Symlink to `~/.grok2/bin/agent-host`                       |
| `/usr/local/bin/gork2`          | Symlink to `~/.grok2/bin/gork`                             |
| `/workspaces`                   | Default working directory                                  |

---

## Related

The monorepo root `Dockerfile` builds this payload as `PROVIDER=grok2`
and installs it alongside legacy Grok Build (`PROVIDER=grok` and
`PROVIDER=all`).  Legacy 1.x uses `~/.grok` and the `grok` command;
Grok Build 2 uses `~/.local/share/grok2`, `~/.grok2`, `grok2`, and
`cursor-agent2`.  The root image also adds `bin/grok2`, `bin/gork2`,
and `bin/cursor-agent2`, and points those `PATH` commands at the
matching names.  The `all` image keeps `GROK_HOME` wrappers for the
Grok Build 2 commands so they do not share `~/.grok` with the legacy
CLI; those wrappers execute `$GROK_HOME/bin/grok2`,
`$GROK_HOME/bin/gork2`, and `$GROK_HOME/bin/cursor-agent2`.  This
directory is a standalone Dockerfile so you can build and document
Grok Build 2 without the multi-agent graph.  The standalone commands
still point at the installer names `bin/grok`, `bin/gork`, and
`bin/agent-host`.
