# Herdr container

Debian-based image with [Herdr](https://herdr.dev/) CLI preinstalled,
plus common editor and search tools (`git`, `ripgrep`, `fd`, `vim`,
`nano`, etc.).

Default user: `user` (set `CONTAINER_USER` at build time).  Working
directory: `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t herdr -f Dockerfile ..
```

From the repository root:

```bash
docker build -t herdr -f herdr/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `HERDR_VERSION`            | `0.8.2`.     | Herdr version to install                                 |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |

Examples (from this directory):

```bash
docker build -t herdr:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
```

Both Dockerfiles copy `herdr/herdr_installer.sh.diff` from the shared
repository root build context.  The patch lets the upstream installer
select `HERDR_VERSION`.

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  herdr herdr
```

Authenticate according to Herdr’s documentation for your environment.

---

## Image layout

| Path                   | Description                 |
|------------------------|-----------------------------|
| `/usr/local/bin/herdr` | Herdr CLI binary (stripped) |
| `/workspaces`          | Default working directory   |

### Persistence

Mount home-directory config or credential paths for persistence.  Use
the paths documented for your Herdr release.

---

## Related

The root `Dockerfile` includes Herdr via multi-stage targets.  This
directory provides a standalone build without the multi-agent graph.
