# Aider container

Debian-based image with [Aider](https://aider.chat/) preinstalled, plus
common editor and search tools (`git`, `ripgrep`, `fd`, `vim`, `nano`,
etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t aider -f Dockerfile ..
```

From the repository root:

```bash
docker build -t aider -f aider/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `AIDER_VERSION`            | `0.86.2`     | `aider-chat` version installed with uv                   |
| `NANO_CLASSIC_KEYBINDINGS` | *(unset)*    | Set to `yes` for classic nano keybindings                |

Examples (from this directory):

```bash
docker build -t aider:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t aider:0.86.2 -f Dockerfile \
  --build-arg AIDER_VERSION=0.86.2 ..
```

The builder installs [uv](https://docs.astral.sh/uv/) from Astral, then
runs `uv tool install --force --python python3.12 --with pip
aider-chat@${AIDER_VERSION}`.  The final image copies that UV tools tree
and symlinks `aider` to `/usr/local/bin/aider`.

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  -e ANTHROPIC_API_KEY \
  aider aider
```

Pass your model provider's required API keys.  See [Aider
docs](https://aider.chat/docs/) for model selection and auth options.

---

## Image layout

| Path                                              | Description                                         |
|---------------------------------------------------|-----------------------------------------------------|
| `/home/user/.local/share/uv`                      | UV tools tree (Aider + Python 3.12 environment)     |
| `/home/user/.local/share/uv/tools/aider-chat/bin` | Aider binary and its tool environment               |
| `/usr/local/bin/aider`                            | Symlink to the Aider binary under the UV tools tree |
| `/workspaces`                                     | Default working directory                           |

The `uv` CLI itself is used only during the build and is not copied
into the runtime image.

### Persistence

Ephemeral containers lose home-directory state.  Mount host paths to
persist history, config, or caches:

```bash
docker run --rm -it \
  -v "$HOME/.aider:/home/user/.aider" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  aider aider
```

Config paths vary by Aider version; mount those documented for your
release.

---

### Files to extract outside the container

If not bind-mounting state, copy these paths from the container
before removal.  Replace `/home/user` with your `CONTAINER_USER`.

| Path                               | Purpose                                                                                          | Needed for                |
|------------------------------------|--------------------------------------------------------------------------------------------------|---------------------------|
| `/home/user/.aider.conf.yml`       | Global Aider configuration (model defaults, options; may contain API keys if you put them there) | User settings             |
| `/home/user/.aider/`               | Per-user Aider data/cache/model metadata created by Aider                                        | User-level cache/metadata |
| `<project>/.aider.chat.history.md` | Chat/session transcript for the project                                                          | Session history           |
| `<project>/.aider.input.history`   | Input command history for the project                                                            | Session input history     |

The minimum files needed to retain a project's Aider session are:

- `.aider.chat.history.md`
- `.aider.input.history`

These live in the project directory, typically `/workspaces/project` in
this image.  If you mount your host project directory into
`/workspaces/project`, those files persist automatically with that
mount.

If you also want to preserve Aider's global settings or model metadata,
extract:

- `/home/user/.aider.conf.yml`
- `/home/user/.aider/`

If you want to preserve the repo-map cache for faster startup, also copy
`<project>/.aider.tags.cache.v3/`.  It is not required for chat/session
data, only performance.

Example:

```bash
docker cp aider:/home/user/.aider ./aider-home
docker cp aider:/home/user/.aider.conf.yml ./aider.conf.yml
docker cp aider:/workspaces/project/.aider.chat.history.md ./project/
docker cp aider:/workspaces/project/.aider.input.history ./project/
```

for user data or session information.

The monorepo root `Dockerfile` can also include Aider via multi-stage
targets (`PROVIDER=aider` or `all`).  This directory is a standalone
build so you can image Aider without the multi-agent graph.
