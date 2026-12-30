# OpenWiki container

Debian-based image with
[OpenWiki](https://www.npmjs.com/package/openwiki) preinstalled on a
bundled Node.js runtime, plus common editor and search tools (`git`,
`ripgrep`, `fd`, `vim`, `nano`, etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t openwiki -f Dockerfile ..
```

From the repository root:

```bash
docker build -t openwiki -f openwiki-agent/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |
| `NODE_VERSION`             | `v26.13.1`   | Node.js version to install                               |
| `NPM_VERSION`              | (unset)      | npm version to upgrade/downgrade to                      |
| `OPENWIKI_VERSION`         | `0.6.1`      | npm version tag or version number                        |

If `NPM_VERSION` is set, npm is changed to that version; otherwise, the
version bundled with Node.js is kept.

Examples (from this directory):

```bash
docker build -t openwiki:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t openwiki:pinned -f Dockerfile \
  --build-arg OPENWIKI_VERSION=0.4.3 ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  openwiki openwiki
```

Configure OpenWiki according to its documentation for your version.

---

## Image layout

| Path                                                  | Description               |
|-------------------------------------------------------|---------------------------|
| `/usr/local/node-<version>/`                          | Bundled Node.js runtime   |
| `/usr/local/node-<version>/lib/node_modules/openwiki` | OpenWiki npm package      |
| `/usr/local/bin/openwiki`                             | Symlink to `dist/cli.js`  |
| `/usr/local/bin/*`                                    | Node/npm binaries         |
| `/workspaces`                                         | Default working directory |

### Persistence

Mount home-directory or project data paths to persist generated content
and config.  Use the paths documented for your OpenWiki release.

---

## Related

The root `Dockerfile` includes OpenWiki via multi-stage targets.  This
directory provides a standalone build without the multi-agent graph.
