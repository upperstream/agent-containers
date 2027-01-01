# Grok Build 2 container

Debian-based image with [Grok Build 2](https://docs.grok.com/build/whats-new)
(the unified terminal CLI installed from
[`x.ai/cli/unified/install.sh`](https://x.ai/cli/unified/install.sh)),
plus editor and search tools (`git`, `ripgrep`, `fd`, `vim`, `nano`, etc.).
Install and state live under `/home/user/.grok2` (`GROK_HOME`).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

Commands on `PATH` are `grok2` and `cursor-agent2` (wrappers that set
`GROK_HOME` and run the unified `grok` and `agent-host` binaries).  On
the unified feed, `grok2 --version` reports a `2.x` release.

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

Unlike the [legacy `grok/` image](../grok/README.md), the unified
installer keeps install assets and mutable state in one tree (here under
`~/.grok2` instead of the upstream default `~/.grok`):

| Kind              | Location under `~/.grok2`                                        | Purpose                                         |
|-------------------|------------------------------------------------------------------|-------------------------------------------------|
| **Install**       | `bin/`, `downloads/`, `docs/`, `runtime/`                        | Binaries, bundled docs, unpacked daemon payload |
| **Mutable state** | `config.toml`, `auth.json`, `sessions/`, `memory/`, logs, skills | Auth, settings, history, cross-session memory   |

`bin/grok`, `bin/agent`, and `bin/gork` are symlinks to `agent-host`,
which points at `downloads/agent-host-<version>-<platform>`.

`/usr/local/bin/grok2` and `/usr/local/bin/cursor-agent2` are small
wrappers that honour `GROK_HOME` (default `~/.grok2`).  Override
`GROK_HOME` when needed.

Sessions use the same cwd-encoded layout as the legacy CLI:

```text
~/.grok2/sessions/<url-encoded-cwd>/<session-id>/
```

---

## Persistence beyond the container

Bind-mount a host directory to `/home/user/.grok2`.  The repository’s
Compose files use `${GROK2_HOME:-$HOME/grok2_home}` for this path
(legacy Grok Build 1.x continues to use `${GROK_HOME:-$HOME/grok_home}`
on `~/.grok`).

Substitute `user` if you set `CONTAINER_USER`.  Grok creates or updates
`config.toml`, `auth.json`, `sessions/`, and other state on the volume.

Do not bind-mount an empty host directory over `~/.grok2`.  A mount
hides the image’s `bin/` and `downloads/` trees, so the CLI will not run
until the volume contains a full install tree (for example after copying
from a fresh container or reusing a volume populated by an earlier run).

Updates via `grok2` and `grok update` write into `~/.grok2` on the
running container.  Rebuilding the image with a new `GROK2_VERSION`
refreshes the baked-in install for runs without a bind mount.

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

| Path                           | Description                                        |
|--------------------------------|----------------------------------------------------|
| `/home/user/.grok2`            | Unified install bundle and user state              |
| `/usr/local/bin/grok2`         | Wrapper; runs `~/.grok2/bin/grok` with `GROK_HOME` |
| `/usr/local/bin/cursor-agent2` | Wrapper; runs `~/.grok2/bin/agent-host`            |
| `/workspaces`                  | Default working directory                          |

---

## Related

The monorepo root `Dockerfile` builds this payload as `PROVIDER=grok2`
and installs it alongside legacy Grok Build (`PROVIDER=grok` and
`PROVIDER=all`).  Legacy 1.x uses `~/.grok` and the `grok` command;
Grok Build 2 uses `~/.grok2`, `grok2`, and `cursor-agent2`.  This
directory is a standalone Dockerfile so you can build and document Grok
Build 2 without the multi-agent graph.
