# Pi coding agent container

Debian-based image with
[@earendil-works/pi-coding-agent](https://www.npmjs.com/package/@earendil-works/pi-coding-agent)
(`pi`) preinstalled on a bundled Node.js runtime, plus common editor and
search tools (`git`, `ripgrep`, `fd`, `vim`, `nano`, etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t pi -f Dockerfile ..
```

From the repository root:

```bash
docker build -t pi -f pi/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |
| `NODE_VERSION`             | `v26.13.1`   | Node.js version to install                               |
| `NPM_VERSION`              | (unset)      | npm version to upgrade/downgrade to                      |
| `PI_VERSION`               | `1.0.0`      | npm version of `@earendil-works/pi-coding-agent`         |

If `NPM_VERSION` is set, npm is changed to that version; otherwise, the
version bundled with Node.js is kept.

Examples (from this directory):

```bash
docker build -t pi:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t pi:pinned -f Dockerfile \
  --build-arg PI_VERSION=1.0.0 ..
```

The package is installed with `npm install -g --ignore-scripts`.

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  pi pi
```

Configure API keys and providers according to Pi’s documentation for
your version.

---

## Image layout

| Path                                                                         | Description               |
|------------------------------------------------------------------------------|---------------------------|
| `/usr/local/node-<version>/`                                                 | Bundled Node.js runtime   |
| `/usr/local/node-<version>/lib/node_modules/@earendil-works/pi-coding-agent` | Pi package                |
| `/usr/local/bin/pi`                                                          | Symlink to `dist/cli.js`  |
| `/usr/local/bin/*`                                                           | Node/npm binaries         |
| `/workspaces`                                                                | Default working directory |

`fd-find` and `ripgrep` are ensured in the production stage in addition
to the shared editor toolkit.

### Persistence

Mount home-directory config or credential paths for persistence.  Use
the paths documented for your Pi release.

---

## Related

The root `Dockerfile` includes Pi via multi-stage targets (`PROVIDER=pi`
or `all`).  This standalone build avoids the multi-agent graph.
