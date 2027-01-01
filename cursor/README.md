# Cursor Agent container

Debian-based image with [Cursor Agent](https://cursor.com/) CLI
(`agent` and `cursor-agent`), plus common editor and search tools
(`git`, `ripgrep`, `fd`, `vim`, `nano`, etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t cursor -f Dockerfile ..
```

From the repository root:

```bash
docker build -t cursor -f cursor/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |

Examples (from this directory):

```bash
docker build -t cursor:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  cursor cursor-agent
```

Authenticate according to Cursor Agent documentation for your
environment.

---

## Image layout

| Path                                             | Description                                  |
|--------------------------------------------------|----------------------------------------------|
| `/home/user/.local/share/cursor-agent/versions/` | Installed agent version tree                 |
| `/usr/local/bin/agent`                           | Symlink into the installed version directory |
| `/usr/local/bin/cursor-agent`                    | Symlink into the installed version directory |
| `/workspaces`                                    | Default working directory                    |

### Persistence

The agent binary tree is at `/home/user/.local/share/cursor-agent/`.
If bind-mounting this path, ensure the host tree contains a valid
install (or seed it from the image).  Otherwise, keep install assets in
the image and only mount config/auth directories the agent documents.

```bash
# Example: keep host config separate from image install
docker run --rm -it \
  -v "$HOME/.cursor:/home/user/.cursor" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  cursor cursor-agent
```

Adjust mount paths to match the locations your Cursor Agent version
actually uses.

---

## Related

The root `Dockerfile` can include Cursor Agent via multi-stage targets.
This directory provides a standalone `cursor-agent` build without the
multi-agent graph.
