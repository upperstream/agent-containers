# Antigravity (agy) container

Debian-based image with Google’s [Antigravity
CLI](https://antigravity.google/) (`agy`) preinstalled, plus common
editor and search tools (`git`, `ripgrep`, `fd`, `vim`, `nano`, etc.).

Default user: `user` (override at build time via `CONTAINER_USER`).
Working directory: `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t antigravity -f Dockerfile ..
```

From the repository root:

```bash
docker build -t antigravity -f antigravity/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |
| `ANTIGRAVITY_VERSION`      | `1.5.22`     | Antigravity CLI release version (`latest` or a version)  |

Examples (from this directory):

```bash
docker build -t antigravity:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t antigravity:1.5.22 -f Dockerfile \
  --build-arg ANTIGRAVITY_VERSION=1.5.22 ..
```

The builder uses `debian:trixie-slim` and downloads the prebuilt GitHub
release tarball (`agy_cli_linux_<arch>.tar.gz`) for the current
architecture (`x64`/`arm64`).  Set `ANTIGRAVITY_VERSION` to `latest` (or
empty) to install the latest GitHub release.

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  antigravity agy
```

Authenticate according to the Antigravity CLI documentation for your
environment.

---

## Image layout

| Path                 | Description               |
|----------------------|---------------------------|
| `/usr/local/bin/agy` | Antigravity CLI binary    |
| `/workspaces`        | Default working directory |

### Persistence

Mount home-directory config or credential paths the CLI creates (e.g.
under `/home/user/.config` or a tool-specific directory) for persistence
across runs.  Follow the Antigravity installer documentation for
version-specific paths.

---

## Related

The root `Dockerfile` can include Antigravity via multi-stage targets.
This directory provides a standalone build for `agy` without the
multi-agent graph.
