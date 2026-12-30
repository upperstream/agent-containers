# OpenClaw container

Debian-based image with
[OpenClaw](https://www.npmjs.com/package/openclaw) preinstalled on a
bundled Node.js runtime and editor/search tools (`git`,
`ripgrep`, `fd`, `vim`, `nano`, etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t openclaw -f Dockerfile ..
```

From the repository root:

```bash
docker build -t openclaw -f openclaw/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |
| `NODE_VERSION`             | `v26.13.1`   | Node.js version to install                               |
| `NPM_VERSION`              | (unset)      | npm version to upgrade/downgrade to                      |
| `OPENCLAW_VERSION`         | `2026.7.35`  | npm version tag, e.g. `latest` or `2026.7.35`            |

If `NPM_VERSION` is set, npm is changed to that version; otherwise, the
version bundled with Node.js is kept.

Examples (from this directory):

```bash
docker build -t openclaw:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t openclaw:2026.7.35 -f Dockerfile \
  --build-arg OPENCLAW_VERSION=2026.7.35 ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  openclaw openclaw
```

Configure auth and providers according to OpenClaw’s documentation for
your version.

---

## Image layout

| Path                                                  | Description               |
|-------------------------------------------------------|---------------------------|
| `/usr/local/node-<version>/`                          | Bundled Node.js runtime   |
| `/usr/local/node-<version>/lib/node_modules/openclaw` | OpenClaw npm package      |
| `/usr/local/bin/openclaw`                             | Symlink to `openclaw.mjs` |
| `/usr/local/bin/*`                                    | Node/npm binaries         |
| `/workspaces`                                         | Default working directory |

### Persistence

Mount home-directory config or credential paths for persistence.  Use
the paths documented for your OpenClaw release.

---

## Related

The root `Dockerfile` supports OpenClaw via multi-stage targets.  This
standalone build includes Node, the package, and its symlink without
duplicate `useradd` or the multi-agent graph.
