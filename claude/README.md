# Claude Code container

Debian-based image with [Claude Code](https://claude.ai/) CLI
preinstalled, plus common editor and search tools (`git`, `ripgrep`,
`fd`, `vim`, `nano`, etc.).

Claude Code uses the official installer
(`curl -fsSL https://claude.ai/install.sh | bash -s "${CLAUDE_VERSION}"`).
Default `CLAUDE_VERSION` is `2.1.334`; override at build time to pin a
different version, or set it to `latest` or `stable` to track a release
channel instead.

Default user: `user` (set `CONTAINER_USER` at build time).  Working
directory: `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t claude -f Dockerfile ..
```

From the repository root:

```bash
docker build -t claude -f claude/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                              |
|----------------------------|--------------|----------------------------------------------------------|
| `CLAUDE_VERSION`           | `2.1.334`    | Claude Code version to install (or `latest`/`stable`)    |
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                       |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling) |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                |

Examples (from this directory):

```bash
docker build -t claude:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t claude:latest -f Dockerfile ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e ANTHROPIC_API_KEY \
  claude claude
```

Authenticate with `ANTHROPIC_API_KEY` or the CLI's login flow.
Credentials and settings usually reside in `~/.claude`.

---

## Image layout

| Path                    | Description               |
|-------------------------|---------------------------|
| `/usr/local/bin/claude` | Claude Code CLI binary    |
| `/workspaces`           | Default working directory |

### Persistence

Containers lose home-directory state on removal.  Mount Claude config
and related paths to retain login and settings:

```bash
docker run --rm -it \
  -v "$HOME/.claude:/home/user/.claude" \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e ANTHROPIC_API_KEY \
  claude claude
```

Also consider mounting project-level `.claude/` settings with the
workspace volume (already included when you bind the project root).

---

## Related

The root `Dockerfile` includes Claude via multi-stage targets
(`PROVIDER=claude` or `all`).  This directory provides a standalone
build without the multi-agent graph.
