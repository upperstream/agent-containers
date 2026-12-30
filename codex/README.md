# Codex container

Debian-based image with OpenAI [Codex CLI](https://chatgpt.com/codex)
preinstalled.  It includes common editors and search tools: `emacs`,
`fd`, `git`, `mg`, `micro`, `nano`, `ripgrep`, and `vim`.

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t codex -f Dockerfile ..
```

From the repository root:

```bash
docker build -t codex -f codex/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                            |
|----------------------------|--------------|--------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                     |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds development tools) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings              |
| `CODEX_RELEASE`            | `0.173.0`    | Pin release, e.g. `0.142.5` or `latest`                |
| `CODEX_HOME`               | `/usr/local/codex` | Codex CLI path required by runtime copies        |
| `CODEX_INSTALL_DIR`        | `/usr/local/bin` | Codex CLI executable directory                     |

Examples (from this directory):

```bash
docker build -t codex:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t codex:0.142.5 -f Dockerfile \
  --build-arg CODEX_RELEASE=0.142.5 ..
```

The installer is run with `CODEX_NON_INTERACTIVE=1`.

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  codex codex
```

Authenticate via `OPENAI_API_KEY` or the CLI login flow.  The executable
is linked at `/usr/local/bin/codex`, which is on `PATH`.  Configuration
and session data live separately under `~/.codex`.

---

## Image layout

| Path                          | Description                 |
|-------------------------------|-----------------------------|
| `/usr/local/codex`            | Codex installation          |
| `/usr/local/bin/codex`        | Symlink to the Codex CLI     |
| `/home/user/.codex`           | Configuration and data      |
| `/workspaces`                 | Default working directory   |

### Persistence

Mount a state directory at `/home/user/.codex` when starting Codex.
The installation remains in `/usr/local/codex`, so an empty state
directory does not hide installed files or break the Codex symlink.

```bash
docker run --rm -it \
  -v "$PWD/.codex:/home/user/.codex" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e OPENAI_API_KEY \
  codex codex
```

The host-side `.codex` directory retains data after container removal
for later containers using the same mount.  Add `.codex/` to the
project's `.gitignore`; it can contain credentials and private session
data and must not be committed.

If the image was built with a different `CONTAINER_USER`, replace `user`
in `/home/user/.codex` with that user's name.  Mount additional paths if
your Codex version documents other state locations.

---

## Related

The monorepo root `Dockerfile` can also include Codex via multi-stage
targets.  This directory is a standalone build so you can image Codex
without the multi-agent graph.
