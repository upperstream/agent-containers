# OpenCode container

Debian-based image with [OpenCode](https://opencode.ai/) CLI
preinstalled, plus common editor and search tools (`git`, `ripgrep`,
`fd`, `vim`, `nano`, etc.).

Default user: `user` (set `CONTAINER_USER` at build time).  Working
directory: `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t opencode -f Dockerfile ..
```

From the repository root:

```bash
docker build -t opencode -f opencode/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |
| `OPENCODE_VERSION`         | `1.18.34`    | OpenCode version to install                              |

Examples (from this directory):

```bash
docker build -t opencode:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t opencode:1.18.34 -f Dockerfile \
  --build-arg OPENCODE_VERSION=1.18.34 ..
```

The installer uses `--no-modify-path`; the binary is copied to
`/usr/local/bin/opencode`.  The builder does not strip it, preserving
the Bun-compiled payload at the binary's tail.

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  opencode opencode
```

Authenticate according to OpenCode’s documentation for your environment.

---

## Image layout

| Path                      | Description               |
|---------------------------|---------------------------|
| `/usr/local/bin/opencode` | OpenCode CLI binary       |
| `/workspaces`             | Default working directory |

### Persistence

The image only copies the binary to `/usr/local/bin`.  Persist the
OpenCode share, state, and configuration directories to retain data
beyond the container lifespan.  The provided Docker
Compose configuration expects `$HOME/opencode_home` to contain
`share/opencode` and `state/opencode`, and retains configuration in
`$HOME/.config/opencode`:

```bash
docker run --rm -it \
  -v "$HOME/.config/opencode:/home/user/.config/opencode" \
  -v "$HOME/opencode_home/share/opencode:/home/user/.local/share/opencode" \
  -v "$HOME/opencode_home/state/opencode:/home/user/.local/state/opencode" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  opencode opencode
```

Notice: When mounting a host directory over install assets, ensure the
host tree is complete.  Otherwise, keep the image binary in
`/usr/local/bin` and mount only mutable config/session data.

---

## Related

The monorepo root `Dockerfile` can also include OpenCode via multi-stage
targets.  This directory is a *standalone* build so you can image
OpenCode without the multi-agent graph.
