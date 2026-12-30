# Cline container

Debian-based image with [Cline](https://cline.bot/) CLI preinstalled
(Node.js + npm package), plus common editor and search tools (`git`,
`ripgrep`, `fd`, `vim`, `nano`, etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t cline -f Dockerfile ..
```

From the repository root:

```bash
docker build -t cline -f cline/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CLINE_RELEASE`            | `3.0.76`     | Pin Cline: e.g. `nightly` or `3.0.76`                    |
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |
| `NODE_VERSION`             | `v26.13.1`   | Node.js version to install                               |
| `NPM_VERSION`              | (unset)      | npm version to upgrade/downgrade to                      |

If `NPM_VERSION` is set, npm is changed to that version; otherwise, the
version bundled with Node.js is kept.

Examples (from this directory):

```bash
docker build -t cline:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t cline:3.0.76 -f Dockerfile \
  --build-arg CLINE_RELEASE=3.0.76 ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  cline cline
```

Authenticate according to Cline’s documentation (API keys or provider
login as required).

---

## Image layout

| Path                                               | Description               |
|----------------------------------------------------|---------------------------|
| `/usr/local/node-<version>/`                       | Bundled Node.js runtime   |
| `/usr/local/node-<version>/lib/node_modules/cline` | Cline npm package         |
| `/usr/local/bin/cline`                             | Symlink to the Cline CLI  |
| `/usr/local/bin/*`                                 | Node/npm binaries         |
| `/workspaces`                                      | Default working directory |

### Persistence

Mount home-directory config or credential paths for persistence.  Use
the paths documented for your Cline release.

---

## Related

The root `Dockerfile` includes Cline via multi-stage targets.  This
directory provides a standalone build without the multi-agent graph.
