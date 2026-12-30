# Droid (Factory) container

Debian-based image with [Factory Droid](https://app.factory.ai/) CLI
(`droid`) preinstalled on a bundled Node.js runtime, plus common
editor and search tools (`git`, `ripgrep`, `fd`, `vim`, `nano`, etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t droid -f Dockerfile ..
```

From the repository root:

```bash
docker build -t droid -f droid/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `DROID_VERSION`            | `0.209.0`    | `latest` or a version of the `droid` npm package         |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |
| `NODE_VERSION`             | `v26.13.1`   | Node.js version to install                               |
| `NPM_VERSION`              | (unset)      | npm version to upgrade/downgrade to                      |

If `NPM_VERSION` is set, npm is upgraded or downgraded to that version.
Otherwise, the npm bundled with Node.js is kept.

Examples (from this directory):

```bash
docker build -t droid:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t droid:pinned -f Dockerfile \
  --build-arg DROID_VERSION=0.200.0 ..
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
  droid droid
```

Authenticate according to Factory / Droid documentation for your
environment.

---

## Image layout

| Path                                               | Description                           |
|----------------------------------------------------|---------------------------------------|
| `/usr/local/node-<version>/`                       | Bundled Node.js runtime               |
| `/usr/local/node-<version>/lib/node_modules/droid` | `droid` launcher shim package         |
| `/usr/local/bin/droid`                             | Symlink to `droid/bin/droid` launcher |
| `/usr/local/bin/*`                                 | Node/npm binaries                     |
| `/workspaces`                                      | Default working directory             |

### Persistence

To persist Droid's home-directory config or credentials across runs,
mount the paths documented for your Droid release.

---

## Related

The root `Dockerfile` can include Droid via multi-stage targets
(`PROVIDER=droid` or `PROVIDER=all`).  This directory provides
standalone Droid builds without the multi-agent graph.
