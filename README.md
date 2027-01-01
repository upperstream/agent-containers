# agent-containers

Debian-based Docker images for terminal coding agents and related CLIs.
Each image includes a non-root user, a shared editor/search toolkit, and
one agent (standalone builds) or many agents (root multi-stage `all`
image).

Use this repo in either of two ways:

1. **Standalone image** - build only the agent you need from
   `./<agent>/Dockerfile` (smaller, focused docs next to the install).
2. **Root multi-stage image** - build from the top-level
   [`Dockerfile`](Dockerfile) with `PROVIDER=<stage>` or `PROVIDER=all`.

Agent-specific install details, version pins, auth, and persistence
notes live in each agent's README (linked below).  This document covers
the shared layout and how to build.

## Dockerfile and Docker Compose

The root [`Dockerfile`](Dockerfile) defines build stages, installed
tools, and default runtime settings.  Build it with `docker build` and
run the image with `docker run`; Docker Compose is optional.

The [`docker-compose.yml`](docker-compose.yml) file is an optional
Docker Compose wrapper using the repository root as build context.  It
reuses the Dockerfile, supplying build arguments, host-directory mounts,
and interactive shell settings for `agents` without duplicating the
image build configuration.

For rootless Podman, add the
[`docker-compose.podman.yml`](docker-compose.podman.yml) override after
the other Compose files.  It uses `userns_mode: keep-id` for `agents` to
map the host user's UID/GID to the same container IDs, preserving
bind-mounted file ownership.  The top-level `x-podman.in_pod: false`
disables automatic pod creation in podman-compose so the service can use
its own user namespace.  Docker does not support `keep-id`; do not use
this file with Docker:

```bash
podman compose -f docker-compose.yml -f docker-compose.podman.yml up
```

## Dev Container

The `.devcontainer/` directory provides separate Docker and Podman
configurations for developing in this repository.  Both include the
agent tools and sibling Docker and Podman builders for build tests.

See the [Dev Container guide](.devcontainer/README.md) for setup and
opening either configuration in VS Code or with the Dev Container CLI,
host-directory mounts, and builder troubleshooting.  Select both the
configuration and the matching host engine; the Podman configuration
does not switch the engine executable automatically.

---

## Agents

| Agent              | Standalone dir                       | Root `PROVIDER` | Entrypoint        | Docs                               |
|--------------------|--------------------------------------|-----------------|-------------------|------------------------------------|
| Aider              | [`aider/`](aider/)                   | `aider`         | `aider`           | [README](aider/README.md)          |
| Antigravity        | [`antigravity/`](antigravity/)       | `antigravity`   | `agy`             | [README](antigravity/README.md)    |
| Claude Code        | [`claude/`](claude/)                 | `claude`        | `claude`          | [README](claude/README.md)         |
| Cline              | [`cline/`](cline/)                   | `cline`         | `cline`           | [README](cline/README.md)          |
| Codex              | [`codex/`](codex/)                   | `codex`         | `codex`           | [README](codex/README.md)          |
| GitHub Copilot CLI | [`copilot/`](copilot/)               | `copilot`       | `copilot`         | [README](copilot/README.md)        |
| Crush              | [`crush/`](crush/)                   | `crush`         | `crush`           | [README](crush/README.md)          |
| Cursor Agent       | [`cursor/`](cursor/)                 | `cursor`        | `cursor-agent`    | [README](cursor/README.md)         |
| Droid (Factory)    | [`droid/`](droid/)                   | `droid`         | `droid`           | [README](droid/README.md)          |
| Gemini CLI         | [`gemini/`](gemini/)                 | `gemini`        | `gemini`          | [README](gemini/README.md)         |
| Grok Build         | [`grok/`](grok/)                     | `grok`          | `grok`            | [README](grok/README.md)           |
| Grok Build 2       | [`grok2/`](grok2/)                   | `grok2`         | `grok2`           | [README](grok2/README.md)          |
| Herdr              | [`herdr/`](herdr/)                   | `herdr`         | `herdr`           | [README](herdr/README.md)          |
| Hermes Agent       | [`hermes/`](hermes/)                 | `all` only      | `hermes`          | [README](hermes/README.md)         |
| Kilo               | [`kilo/`](kilo/)                     | `kilo`          | `kilo`            | [README](kilo/README.md)           |
| Kiro CLI           | [`kiro/`](kiro/)                     | `kiro`          | `kiro-cli`        | [README](kiro/README.md)           |
| OpenClaw           | [`openclaw/`](openclaw/)             | `openclaw`      | `openclaw`        | [README](openclaw/README.md)       |
| OpenCode           | [`opencode/`](opencode/)             | `opencode`      | `opencode`        | [README](opencode/README.md)       |
| OpenWiki           | [`openwiki-agent/`](openwiki-agent/) | `openwiki`      | `openwiki`        | [README](openwiki-agent/README.md) |
| Pi coding agent    | [`pi/`](pi/)                         | `pi`            | `pi`              | [README](pi/README.md)             |
| All of the above   |                                      | `all` (default) | (each entrypoint) | This file                          |

## Shared conventions

All images (standalone and root) share the same runtime shape unless an
agent README says otherwise:

| Item                      | Default                                                                                     |
|---------------------------|---------------------------------------------------------------------------------------------|
| Base OS                   | `debian:trixie-slim`                                                                        |
| User                      | `user` (`CONTAINER_USER`)                                                                   |
| Working directory         | `/workspaces`                                                                               |
| Editors / tools           | `bubblewrap`, `git`, `ripgrep` (`rg`), `fd-find`, `vim`, `nano`, `emacs-nox`, `mg`, `micro` |
| Production vs development | `ENVIRONMENT=production` or `development`                                                   |
| Final env passthrough     | `EDITOR`, `GIT_EDITOR`, `TERM` (empty unless set at build/run)                              |

**Development** images (`ENVIRONMENT=development`) add `doas`,
`binutils`, `file`, and `tree`, and add the container user to the
`sudo` group.  The root multi-stage image also adds `docker-buildx`,
`docker-cli`, and `podman-remote`.  Their `doas` configuration
requires the container user's password; the account initially has no
usable password.

Optional build arg `NANO_CLASSIC_KEYBINDINGS=yes` writes classic nano
keybindings into the container user's `~/.nanorc`.

The root image and standalone Hermes image install `bubblewrap`,
`ca-certificates`, `curl`, `libatomic1`, and `procps` in their shared
runtime base.

Codex images install `bubblewrap`, `ca-certificates`, `curl`, and
`procps`.  The Codex installation lives in `/usr/local/codex`, with
the executable linked at `/usr/local/bin/codex`.  Configuration and
session data remain separate in the container user's `~/.codex`, so
mounting that directory does not hide the executable.

---

## Build: standalone image

Use Docker with BuildKit or Podman with `COPY --link` support.
Linked copy layers reuse cached unchanged agent files when earlier
layers change, in root, standalone, and Dev Container builder images.

Build a single agent with its standalone Dockerfile when you only need
one tool.  All builds use the repository root as their build context:

```bash
# From the repository root
docker build -t grok -f grok/Dockerfile .
docker build -t claude -f claude/Dockerfile .
docker build -t codex -f codex/Dockerfile .

# From the agent directory, keep the repository root as context
(cd grok && docker build -t grok -f Dockerfile ..)
```

Version pins and agent-specific build args are documented in each [agent
README](#agents).

```bash
docker build -t copilot:stable -f copilot/Dockerfile \
  --build-arg COPILOT_VERSION=stable \
  .

docker build -t grok:dev -f grok/Dockerfile \
  --build-arg ENVIRONMENT=development \
  .
```

---

## Build: root multi-stage Dockerfile

The root [`Dockerfile`](Dockerfile) defines intermediate stages for each
agent and `all`, selecting the payload via `PROVIDER` and the final
flavour via `ENVIRONMENT`:

```text
PROVIDER stage  →  production (chown home)
                       ↓
               ENVIRONMENT=production | development
                       ↓
               USER + WORKDIR /workspaces
```

| `PROVIDER`                                  | Result                                                         |
|---------------------------------------------|----------------------------------------------------------------|
| `all` (default)                             | All agents from the `all` stage on one image                   |
| Stage name from the [agents table](#agents) | Single-agent intermediate stage (e.g. `claude`, `pi`, `droid`) |

Hermes is available through `PROVIDER=all` only; the root Dockerfile has
no `hermes` runtime stage.  Use the [standalone build](hermes/README.md)
for a Hermes-only image.

```bash
# Everything (large image)
docker build -t agents:all .

# One agent via the monorepo graph
docker build -t agents:pi --build-arg PROVIDER=pi .
docker build -t agents:claude --build-arg PROVIDER=claude .
docker build -t agents:droid --build-arg PROVIDER=droid .

# Development variant
docker build -t agents:all-dev \
  --build-arg PROVIDER=all \
  --build-arg ENVIRONMENT=development \
  .
```

### Root build arguments

Declared at the top of the root `Dockerfile` (with current
defaults/comments):

| Argument                   | Default / notes                                                                                    |
|----------------------------|----------------------------------------------------------------------------------------------------|
| `CONTAINER_USER`           | `user`                                                                                             |
| `ENVIRONMENT`              | `production` (`development` adds doas tooling)                                                     |
| `NANO_CLASSIC_KEYBINDINGS` | unset; set to `yes` for classic nano bindings                                                      |
| `PROVIDER`                 | `all`                                                                                              |
| `NODE_VERSION`             | `v26.13.1`; Node.js for all agents, including OpenWiki                                             |
| `NPM_VERSION`              | unset; npm version to upgrade/downgrade to                                                         |
| `AIDER_VERSION`            | `0.86.2`; `aider-chat` version installed with uv                                                   |
| `ANTIGRAVITY_VERSION`      | `1.5.22` (`latest` or a version)                                                                   |
| `CLAUDE_VERSION`           | `2.1.334`; Claude Code version installed (or `latest`/`stable`)                                    |
| `CLINE_RELEASE`            | `3.0.76` (`nightly` or a version)                                                                  |
| `CODEX_RELEASE`            | `0.173.0` (`latest` or a version)                                                                  |
| `CODEX_HOME`               | `/usr/local/codex`; Codex CLI path required by runtime copies                                      |
| `CODEX_INSTALL_DIR`        | `/usr/local/bin`; Codex CLI executable directory                                                   |
| `COPILOT_VERSION`          | `1.0.129` (`latest` or a version)                                                                  |
| `CRUSH_VERSION`            | `v1.2.0` (release tag or `nightly`)                                                                |
| `DROID_VERSION`            | `0.209.0` (version of the `droid` npm package, or `latest`)                                        |
| `GEMINI_API_VERSION`       | `v0.5.0` (Gemini API CLI release tag; `PROVIDER=all` only)                                         |
| `GEMINI_RELEASE`           | `0.55.1` (`latest`, `preview`, or `nightly`)                                                       |
| `GROK_CHANNEL`             | unset                                                                                              |
| `GROK_VERSION`             | `1.0.116` (legacy; `grok` on `PATH`, state under `~/.grok`)                                        |
| `GROK2_CHANNEL`            | unset (`stable` or `alpha` for the unified feed)                                                   |
| `GROK2_VERSION`            | `2.0.25` (`grok2` / `cursor-agent2`; install under `~/.local/share/grok2`, state under `~/.grok2`) |
| `HERMES_VERSION`           | `v1.0.8` (Hermes git tag or branch; `PROVIDER=all` only)                                           |
| `HERMES_INSTALL_DIR`       | `/home/${CONTAINER_USER}/.local/hermes-agent`                                                      |
| `HERDR_VERSION`            | `0.8.2`                                                                                            |
| `KILO_VERSION`             | `7.8.1`                                                                                            |
| `KIRO_CHANNEL`             | unset                                                                                              |
| `KIRO_FORCE`               | unset; non-empty passes `--force`                                                                  |
| `OPENCLAW_VERSION`         | `2026.7.35` (`latest` or a version)                                                                |
| `OPENCODE_VERSION`         | `1.18.34`                                                                                          |
| `OPENWIKI_VERSION`         | `0.6.1` (`latest` or a version)                                                                    |
| `PI_VERSION`               | `1.0.0` (`latest` or a version)                                                                    |

The root image sets `GROK2_HOME` to
`/home/${CONTAINER_USER}/.grok2`.  The `all` stage's `grok2`, `gork2`,
and `cursor-agent2` wrappers use `GROK2_HOME` as `GROK_HOME`, falling
back to `$HOME/.grok2` when unset or empty, then execute the matching
`$GROK_HOME/bin` names (`grok2`, `gork2`, and `cursor-agent2`).  The
selected path must exist inside the container; this does not create a
bind mount.  Override the stored value at runtime with
`docker run -e GROK2_HOME=...`.

Note for npm: When `NPM_VERSION` is set, the npm will be upgraded or
downgraded to the specified version.  Otherwise the npm bundled with
Node.js is kept.

Use standalone Dockerfiles for a single agent and docs next to its
install path.  Both standalone and root Dockerfiles share the repository
root build context.  Use the root Dockerfile for one image with many
agents on `PATH`, or to iterate on the shared multi-stage graph.

### What `PROVIDER=all` installs

The `all` stage copies builders into `/usr/local/bin` (or home trees)
and adds symlinks for Node-based CLIs and tools that live under home:

`aider`, `agy`, `claude`, `cline`, `codex`, `copilot`, `crush`,
`cursor-agent`, `cursor-agent2`, `droid`, `gemini`, `gemini-api`,
`gork2`, `grok`, `grok2`, `herdr`, `hermes`, `kilo`, `kiro-cli`,
`openclaw`, `opencode`, `openwiki`, `pi`, plus Node/npm on `PATH`.

The final image includes `$HOME/.local/bin` on `PATH`, including the
Hermes launchers.  Hermes is installed as the container user, with its
source and runtime code under `~/.local/hermes-agent` and UV runtime
files under `~/.local/share/uv`.  Installer-managed runtimes live under
`~/.local/share/hermes/{installs,tools}`, with original launchers under
`~/.local/share/hermes/launchers`.  The `~/.local/bin/hermes*` wrappers
restore missing runtime links before executing the originals.

Aider is installed with [uv](https://docs.astral.sh/uv/)
(`uv tool install --force --python python3.12 --with pip aider-chat@${AIDER_VERSION}`).

Default `AIDER_VERSION` is `0.86.2` for both the root `aider` / `all`
stages and the standalone `aider/` image.  The `uv` CLI is used only
during the build; the runtime image keeps the UV tools tree under
`~/.local/share/uv` and a `/usr/local/bin/aider` symlink.

---

## Build: build.sh helper

[`build.sh`](build.sh) builds and tags production and development
images based on the current git branch, commit, and working tree state:
a modified tree builds `wip`/`dev-wip` (prefixed with the branch name
on non-master branches), while a clean tree builds `latest`/`dev` or a
git tag such as `20260904`/`dev-20260904`.  It uses podman when
available and docker otherwise.  Root and standalone builds use the
repository root as their build context, including with Build Cloud.

```bash
# Build and tag the root images (default)
./build.sh

# Build and tag standalone images
./build.sh grok pi openwiki

# Build everything, continuing past failures
./build.sh -k -a

# Build using Docker Build Cloud
./build.sh --cloud acme/default

# Show help
./build.sh -h

# Run the built-in self-test
./build.sh --test
```

Providers:

- (no argument) or `root` - the root Dockerfile only (image: `agents`)
- `<directory name>` - standalone build for that provider (image:
  `<directory name>`), e.g. `grok`.  OpenWiki is `openwiki` (directory
  `openwiki-agent`).

Options:

- `-h`, `-H`, `--help` - show the help message and exit.
- `-k`, `--keep-going` - keep building even when a build fails.
  Without it, the first failure stops the build.
- `-a`, `--all` - build the root Dockerfile and all standalone
  providers.
- `--test` - run the built-in self-test (no other arguments).
- `--cloud ORG/BUILDER` - build with the named Docker Build Cloud
  builder.  The option also accepts `--cloud=ORG/BUILDER` and cannot be
  used with Podman.  Buildx loads each image locally so additional tags
  can be applied.

Options are parsed with POSIX `getopts` and must precede provider
names.  Short options may be grouped, e.g. `-ka` is equivalent to
`-k -a`.  Use `--` to end option parsing explicitly.

Environment:

- `DOCKER` - container engine to use (default: podman if available,
  otherwise docker).

---

## Run

Generic pattern (replace image name and command):

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -w /workspaces/project \
  -e TERM \
  <image> <agent-command>
```

Examples:

```bash
docker run --rm -it -v "$PWD:/workspaces/project" \
    -w /workspaces/project -e XAI_API_KEY grok grok
docker run --rm -it -v "$PWD:/workspaces/project" \
    -w /workspaces/project -e ANTHROPIC_API_KEY claude claude
docker run --rm -it -v "$PWD:/workspaces/project" \
    -w /workspaces/project -e OPENAI_API_KEY codex codex
```

Auth is tool-specific (API keys, device login, GitHub tokens, and so
on).  See each agent README for environment variables and login flows.

### Development image privileges

Development images require the container user's password for `doas`.
Set or replace that password interactively after the container starts.
For the Dev Container Compose configuration, run this command from the
host:

```bash
docker compose \
  -f docker-compose.yml \
  -f .devcontainer/docker-compose.devcontainer.yml \
  exec --user root agents passwd devcontainer
```

For a container started directly from the root development image, use
`docker exec` instead.  The default container user is `user`:

```bash
docker run -d --name agents-dev agents:all-dev "sleep infinity"
docker exec -it --user root agents-dev passwd user
```

The `passwd` command reads the new password from the terminal without
placing it in the image, container environment, or shell command line.
The password remains across container restarts, but it is lost when the
container is removed and recreated.  Test authenticated escalation from
inside the container with `doas id`.

---

## Persistence

Containers are ephemeral.  Config, credentials, and sessions under the
container home (and some tool-specific trees) disappear unless you mount
storage.

The repository ignores Aider files matching `.aider.*` and contents of
Hermes' `.hermes/` and Droid's `.factory/` directories.  These rules
keep local agent state out of git; they do not persist container state
or protect files already tracked by git.

Common patterns:

- Mount only mutable state (auth, config, sessions) and leave install
  assets in the image.
- Mount a full tool home (e.g. `~/.kilo`) only when the host tree is a
  complete install—or seed it from the image first.  For Grok, prepare
  a host directory with dangling `bin`, `completions`, `docs`, and
  `downloads` symlinks and bind-mount it on `~/.grok`; see
  [grok/README.md](grok/README.md).  For Grok Build 2, prepare a host
  directory with dangling `bin`, `docs`, and `downloads` symlinks and
  bind-mount it on `~/.grok2`
  (`${GROK2_HOME:-$HOME/grok2_home}` in Compose); see
  [grok2/README.md](grok2/README.md).
- Use a named volume seeded once from the image for full home
  persistence.

**Caution:** Bind-mounting an empty or partial host directory over a
path that also holds the tool's install (binary, docs, bundled skills)
will hide the image contents and can break the CLI.

Session stores are often keyed by the
**container working directory**.  Use a stable `-w` path (this repo
defaults to `/workspaces`) so resumes work
across runs.

Detailed mount recipes for tools that install into a home directory
(especially Grok, Hermes, and Kilo) are in those agents' READMEs.

For Hermes, the installed checkout is under `~/.local/hermes-agent`,
outside the data home.  Both Compose files mount the whole
`${HERMES_HOME:-$HOME/.hermes}` directory at the container user's
`~/.hermes`, persisting `.env`, `auth.json`, `state.db`, `profiles/`,
and other state.  An empty directory works; no regular `config.yaml`
file is required beforehand.  The Dev Container overlay masks the
whole inherited `/home/user/.hermes` mount with `/dev/null`.

The wrappers locate the image home and runtime assets from their
installed path.  They restore missing `installs` and `tools` links in
both the image user's `~/.hermes` and the effective data root selected
by `HERMES_HOME`.  Named profiles share their parent home's runtime
links.  A custom data home does not relocate the installation.  Correct
absolute or relative runtime links are accepted.  Conflicting
directories, files, or foreign or dangling links
are not overwritten; launch fails with instructions to back up and move
those runtime entries aside.  Configuration, credentials, and session
state are not changed.  Rebuilding refreshes runtime assets outside the
mount; do not copy runtime directories into it.  See the
[Hermes persistence guide][hermes-persistence] for bind mounts, named
volumes, and migration of existing homes.

[hermes-persistence]: hermes/README.md#persistence-beyond-the-container

For Gemini API CLI, `docker-compose.yml` and
`.devcontainer/docker-compose.devcontainer.yml` bind-mount
`${GEMINI_API_HOME:-$HOME/.config/gemini-api}` on
`~/.config/gemini-api` to persist its configuration.

For Claude Code, both Compose files bind-mount
`${CLAUDE_HOME:-$HOME/.claude}` on `~/.claude` and set
`CLAUDE_CONFIG_DIR` to that mount point inside the container
(`/home/user/.claude`, or `/home/devcontainer/.claude` in the Dev
Container).  Claude Code then keeps `.claude.json` in that directory
instead of the container user's home, so the file is shared with the
host.  Copy an existing host `~/.claude.json` into `CLAUDE_HOME` to
reuse it.

---

## Repository layout

```text
.
├── Dockerfile                      # Multi-stage: all agents + PROVIDER
├── LICENSE.txt                     # 2-Clause BSD
├── README.md                       # This file
├── AGENTS.md                       # Coding-agent guidance
├── .agents/                        # Instructions to the coding agents
├── .devcontainer/                  # Dev Container configuration
│   ├── README.md                   # Docker, Podman, VS Code and CLI
│   ├── docker/
│   │   └── devcontainer.json
│   ├── podman/
│   │   └── devcontainer.json
│   ├── docker-compose.devcontainer.yml
│   ├── docker_builder.Dockerfile   # Docker daemon for build tests
│   └── podman_builder.Dockerfile   # Podman service for build tests
├── .editorconfig
├── .gitattributes
├── .gitignore
├── .markdownlint.json
├── build.sh                        # Build + tag the agents images
├── tools/
│   └── relpath.sh                  # Shared lexical relative paths
├── tests/
│   ├── docker_build_test.sh        # Build root Dockerfile via docker_builder
│   └── podman_build_test.sh        # Build root Dockerfile via podman_builder
├── aider/                          # Standalone Dockerfile + README
├── antigravity/
├── claude/
├── cline/
├── codex/
├── copilot/
├── crush/
├── cursor/
├── droid/
├── gemini/
├── grok/
├── grok2/
├── herdr/
├── hermes/
├── kilo/
├── kiro/
├── openclaw/
├── opencode/
├── openwiki-agent/
└── pi/
```

Each standalone directory contains:

- `Dockerfile` - self-contained build for that agent
- `README.md` - build args, run examples, image layout, persistence

---

## Contributing with coding agents

Read [AGENTS.md](AGENTS.md) for repository-specific guidance and follow
the documentation standards in `.agents/skills/document-standards/`.

Before every commit, review the intended changes and update relevant
documentation and the existing changelog.  Include those updates in the
commit, leave unaffected documentation unchanged, and exclude unrelated
changes.

Follow the [commit attribution skill][attribution] for attribution
trailers, separately from documentation updates.  Antigravity and Hermes
Agent use `Assisted-By` rather than `Co-Authored-By`; Aider is exempt
because it adds attribution automatically.

[attribution]: .agents/skills/vcs-commit-message-attribution/SKILL.md

---

## License

This project's Dockerfiles, documentation, and other repository content
are licensed under the _2-Clause BSD License_.  See
[`LICENSE.txt`](LICENSE.txt) for the full text.

### Third-party agents

This repository only packages installers and public CLIs.  Each agent
binary, npm package, or tool you install through these images is subject
to its own license and terms of use.  Obtain API keys and accounts from
the respective providers.
