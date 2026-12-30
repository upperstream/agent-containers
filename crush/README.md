# Crush container

Debian-based image with [Crush][] (Charmbracelet) preinstalled from
official GitHub release tarballs, plus common editor and search tools
(`git`, `ripgrep`, `fd`, `vim`, `nano`, `emacs`, `mg`, `micro`, etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t crush -f Dockerfile ..
```

From the repository root:

```bash
docker build -t crush -f crush/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |
| `CRUSH_VERSION`            | `v1.2.0`     | Git tag, e.g. `v0.89.0`, or `nightly`                    |

Examples (from this directory):

```bash
docker build -t crush:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t crush:v0.89.0 -f Dockerfile \
  --build-arg CRUSH_VERSION=v0.89.0 ..
docker build -t crush:nightly -f Dockerfile \
  --build-arg CRUSH_VERSION=nightly ..
```

The builder uses `debian:trixie-slim` and downloads the prebuilt release
tarball (`crush_<version>_Linux_<arch>.tar.gz`) for the current
architecture (`amd64`/`arm64`).  For `nightly`, it resolves the filename
from the nightly `checksums.txt`.

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  crush crush
```

Configure API keys and providers according to Crush's documentation for
your version.

---

## Image layout

| Path                                              | Description               |
|---------------------------------------------------|---------------------------|
| `/usr/local/bin/crush`                            | Crush binary              |
| `/usr/local/share/doc/crush`                      | `LICENSE.md`, `README.md` |
| `/etc/bash_completion_d/crush`                    | Bash completions          |
| `/usr/share/fish/vendor_completions.d/crush.fish` | Fish completions          |
| `/usr/share/zsh/site-functions/_crush`            | Zsh completions           |
| `/usr/local/share/man/man1/crush.1.gz`            | Man page                  |
| `/workspaces`                                     | Default working directory |

### Persistence

For persistence, mount config and data directories Crush creates in the
container user's home.  Use the paths documented for your Crush release.

---

## Related

The root `Dockerfile` can include Crush via multi-stage targets.  This
directory provides a standalone Crush build without the multi-agent
graph.

[Crush]: https://github.com/charmbracelet/crush
  "charmbracelet/crush: Glamourous agentic coding for all 💘"
