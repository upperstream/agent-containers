# Kiro CLI container

Debian-based image with [Kiro CLI](https://cli.kiro.dev/) (`kiro-cli`)
and common editor and search tools (`git`, `ripgrep`,
`fd`, `vim`, `nano`, etc.).

Default user: `user` (set `CONTAINER_USER` at build time).  Working
directory: `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t kiro -f Dockerfile ..
```

From the repository root:

```bash
docker build -t kiro -f kiro/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                                   |
|----------------------------|--------------|---------------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                            |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling)      |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                     |
| `KIRO_CHANNEL`             | (unset)      | Installer channel (`--channel ...` when set)                  |
| `KIRO_FORCE`               | (unset)      | Set to any non-empty value to pass `--force` to the installer |

Examples (from this directory):

```bash
docker build -t kiro:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t kiro:channel -f Dockerfile \
  --build-arg KIRO_CHANNEL=stable ..
docker build -t kiro:force -f Dockerfile \
  --build-arg KIRO_FORCE=1 ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  kiro kiro-cli
```

Authenticate according to Kiro CLI documentation for your environment.

---

## Image layout

| Path                       | Description                                               |
|----------------------------|-----------------------------------------------------------|
| `/usr/local/bin/kiro-cli*` | Kiro CLI binary and any companion binaries (all stripped) |
| `/workspaces`              | Default working directory                                 |

### Persistence

Mount home-directory `kiro-cli` config or credential paths for
persistence.  Use the paths documented for your Kiro release.

---

## Related

The root `Dockerfile` includes Kiro via multi-stage targets.  This
directory provides a standalone build without the multi-agent graph.
