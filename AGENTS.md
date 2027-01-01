# AGENTS.md

Guidance for coding agents working in this repository.  The user-facing
overview is in `README.md`; this file covers only what is not obvious
from reading one or two files.

## What this repository is

The repository contains Dockerfiles, shell scripts, and Markdown only.
There is no application source code, package manager, or compiler.
The "product" is a set of Debian (`debian:trixie-slim`) images that
package third-party coding-agent CLIs.

There are two parallel build definitions for every agent:

- The root `Dockerfile` is a multi-stage graph with a `<agent>_builder`
  stage and a runtime `<agent>` stage per agent, plus an `all` stage.
  `PROVIDER` (default `all`) selects the stage that becomes
  `production`, and `ENVIRONMENT` selects `production` or
  `development` as the final stage.
- Each `<agent>/Dockerfile` is a self-contained copy of the same logic
  (it duplicates `builder_base`, `container_base`, and the agent's
  builder) and ends in its own `production`/`development`/final
  stages.  OpenWiki lives in `openwiki-agent/` but its provider and
  stage name is `openwiki`.

Both definitions use the repository root as their build context.  Select
a standalone Dockerfile with `-f <agent>/Dockerfile .` from that root,
not with the agent directory as context.

The two definitions are not generated from each other.  Every change
to an agent's install logic or version pin must be made by hand in both
places, and the `all` stage in the root `Dockerfile` needs its own
`COPY --from=...` lines and symlinks as well.

## Keeping things in sync

A version bump or install change usually touches all of these:

1. The `ARG <AGENT>_VERSION`/`_RELEASE` default at the top of the root
   `Dockerfile`.
2. The same `ARG` in `<agent>/Dockerfile`.
3. The root build arguments table in `README.md`.
4. The version mentioned in `<agent>/README.md`.
5. An entry under `## [Unreleased][]` in `CHANGELOG.md`.

For example, the Cline 3.0.65 commit (`75d7570`) touched exactly
`CHANGELOG.md`, `Dockerfile`, `README.md`, `cline/Dockerfile`, and
`cline/README.md`.  Drift does happen (a Codex bump once touched only
`codex/Dockerfile`), so check both copies before assuming a version.

The `standalone_providers` list in `build.sh` must be updated when an
agent directory is added or removed.  The self-test hard-codes build
counts derived from that list (for example `t_expect_lines P5 40`,
which is (1 root + 19 standalone) x 2 environments), so update those
numbers too.

## Commands

```sh
# build.sh self-test (no container engine needed; uses a stub engine)
./build.sh --test

# Hermes relocation and launcher tests (no container engine needed)
sh tests/hermes_layout_test.sh

# Build and tag images (podman preferred, docker fallback; override
# with DOCKER=/path/to/engine)
./build.sh                 # root Dockerfile only (image: agents)
./build.sh grok pi         # standalone images
./build.sh -k -a           # root + all standalone, keep going on error

# Build tests, run from inside the Dev Container `agents` service
tests/docker_build_test.sh [DOCKERFILE [CONTEXT]]
tests/podman_build_test.sh [DOCKERFILE [CONTEXT]]
# e.g. tests/docker_build_test.sh cline/Dockerfile .

# Check builder socket access and TCP isolation, from inside `agents`
tests/builder_socket_test.sh
```

Plain `docker build` works too; see `README.md` for examples.  Note
that `build.sh` always passes `NANO_CLASSIC_KEYBINDINGS=yes` and builds
each provider twice (production then development).

The build tests do not use the host engine.  They talk to sibling
Compose services defined in
`.devcontainer/docker-compose.devcontainer.yml` through Unix sockets,
not TCP:

- The `docker_builder` service runs `dockerd`, and clients use
  `DOCKER_HOST=unix:///run/docker-builder/docker.sock`.
- The `podman_builder` service runs `podman system service`, and the
  `podman-remote` client uses
  `CONTAINER_HOST=unix:///run/podman-builder/podman.sock`.

The Compose overlay sets both variables for `agents`, and the scripts
fall back to the same paths when they are unset.  Outside that Dev
Container the sockets do not exist, so the scripts time out after 30
seconds waiting for the daemon.  The `docker` and `podman-remote`
clients exist only in the root image's `development` stage.
`tests/builder_socket_test.sh` also requires `curl`, and fails if
either builder still answers on its former `http://<builder>:2375`
endpoint.

Upgrade commits have been verified by running both build test scripts
against both the root and the standalone Dockerfile.  Full builds
download installers from the internet and can be slow; the root `all`
build is large.

There is no configured linter runner, but the shell scripts carry
`# shellcheck disable=...` directives and `.markdownlint.json` exists,
so keep scripts ShellCheck-clean and Markdown markdownlint-clean.

## Dockerfile conventions and gotchas

- All `ARG` defaults are declared once at the top of each Dockerfile,
  aligned, with a trailing comment listing accepted values (for
  example `# 'latest' or '0.142.5'`).  Stages re-declare the bare `ARG`
  with the comment `# global default`.  Trailing comments on `ARG`
  lines are part of the style; keep the column alignment when editing.
- Version args are expanded with `${VAR:-latest}` or `${VAR:+...}` so
  that an empty value means "latest/unpinned" or "omit the flag".
- A stage-level `ARG` is also visible as an environment variable to
  that stage's `RUN` steps, and some upstream installers read it from
  there.  For example, the Codex installer reads `CODEX_RELEASE`
  (defaulting to `latest`) from its environment, so the pin works
  even though the Dockerfile never passes it explicitly.  Check the
  installer script before concluding a version argument is unused.
- Builders run as root and install into `/root/...`; runtime stages
  `COPY --from=` the result into `/usr/local/bin` or
  `/home/${CONTAINER_USER}/...`.  The `production` stage then
  `chown -R`s the home directory.  Tools that embed absolute
  `/root/...` symlinks (Codex, Grok, Cursor) are re-linked with
  `readlink`/`sed` in the runtime stage; copy that logic exactly when
  touching it.
- Node-based agents (cline, droid, gemini, openclaw, pi, openwiki) get
  Node.js from a tarball under `/usr/local/node-${NODE_VERSION}` built
  in `node_base`, and are symlinked into `/usr/local/bin`.  The
  `openwiki_builder` stage duplicates the Node download instead of
  using `node_base`.
- Do not `strip` Bun-compiled executables (droid, kilo, opencode); it
  destroys the embedded payload.  Only herdr and kiro-cli are stripped
  (via the `bin_stripper` stage).
- Herdr's upstream installer cannot select a version, so
  `herdr/herdr_installer.sh.diff` is applied with `patch` at build
  time.  Both Dockerfiles copy it from `herdr/` in the shared repository
  root build context.  If upstream changes the installer, the patch may
  stop applying.
- Hermes is built by cloning the repository at `HERMES_VERSION` and
  running its `scripts/install.sh` as `CONTAINER_USER`, not a web
  bootstrap script.  Setup, browser, and computer-use installation are
  skipped.  Both Dockerfiles keep the checkout at
  `~/.local/hermes-agent` and UV at `~/.local/share/uv`, relocating
  `installs/` and `tools/` to `~/.local/share/hermes/`.  Original
  `hermes*` launchers live in `~/.local/share/hermes/launchers/`.
  The `hermes/relocate.sh` helper uses `tools/relpath.sh` to rewrite
  runtime links safely, handling absolute and relative original
  targets, directory symlinks, and spaces.  The build also repairs a
  copied UV runtime symlink.  Keep both helper directories in the
  shared repository root build context for both builds.
- The `hermes/container-launcher.sh` wrappers in `~/.local/bin/hermes*`
  restore missing `installs` and `tools` symlinks in the image user's
  `~/.hermes` before executing the original launchers.  They anchor the
  image home and runtime assets from their installed path.  They also
  restore links in the effective data root selected by `HERMES_HOME`;
  named profiles share their parent home's links.  A custom data home
  does not change installation paths.  Correct absolute or relative
  links are accepted.  Real directories or files,
  foreign links, and dangling links are never overwritten: launch fails
  with instructions to back up and move those runtime entries aside.
  Configuration, credentials, and session state are not changed.
  Run `sh tests/hermes_layout_test.sh` to check relocation, empty-home
  recovery, custom data homes, and conflict handling without downloads.
- The root `Dockerfile` has a `hermes_builder` stage but no `hermes`
  runtime stage; Hermes is only reachable there through `PROVIDER=all`.
- `apt-get update` and `apt-get install` must stay in the same `RUN`
  (an explicit past change).
- The `development` stage removes Debian's `dpkg.cfg.d` exclusion
  files, installs extra tools (`opendoas`, `binutils`, `file`, `tree`,
  and in the root image `docker-cli`, `docker-buildx`,
  `podman-remote`), and grants `doas` to group `sudo` with password
  authentication (`permit :sudo`).
- The final stage is `FROM "${ENVIRONMENT}"` and sets `EDITOR`,
  `GIT_EDITOR`, `TERM` from build-time values, `WORKDIR /workspaces`,
  and `USER ${CONTAINER_USER}`.  Only the root image sets
  `ENTRYPOINT ["/bin/sh", "-c"]` and `CMD ["bash"]`.
- `.gitattributes` has a typo (`Dockerfile tet eol=lf`), so the LF rule
  is not actually applied to Dockerfiles.

## build.sh

POSIX `sh`, tab-indented.  Tags are derived from git state (branch,
clean or modified tree, whether HEAD is the tip of `origin/<branch>`,
and any tag on HEAD); the full rule table is in the header comment.
`master` is treated as the main branch name.  A detached HEAD uses the
short commit hash as the branch name.

The self-test is embedded in the same file (`run_tests`, helpers
prefixed `t_`).  It sources nothing; it runs `main` in subshells inside
a scratch git repository with a stub `docker` script (selected via the
`DOCKER` variable) that logs `build`/`tag` calls, then asserts on log
lines and output.  Add new cases in the same style (`t_repo_init`,
`t_run`, `t_logline`, `t_expect_lines`).

## Dev Container and Compose

- `docker-compose.yml` builds the root image as service `agents` with
  user `user` and bind-mounts agent state directories from the host
  (`CLAUDE_HOME`, `CODEX_HOME`, and so on).  Most fall back to
  `$HOME/.<agent>` (for example `CLINE_HOME` to `$HOME/.cline`), but
  `GROK_HOME` falls back to `$HOME/grok_home`, and `KILO_HOME` to
  `$HOME/kilo`, which is mounted at `/mnt/kilo`.
- Hermes mounts the whole `${HERMES_HOME:-$HOME/.hermes}` directory at
  `/home/user/.hermes`.  The Dev Container overlay mounts it at
  `/home/devcontainer/.hermes` and masks the whole inherited
  `/home/user/.hermes` mount with `/dev/null`.  Empty homes work without
  a pre-existing regular `config.yaml`; `.env`, `auth.json`, `state.db`,
  and `profiles/` are persisted.  Named volumes seed initial image
  state, including relative runtime links.  Existing homes or volumes
  with conflicting runtime entries require backup and migration, not
  copying runtime directories into the home.  Rebuilding the image
  refreshes runtime assets outside the mount.
- Podman-only settings live in `docker-compose.podman.yml`, layered
  last with `-f`: `userns_mode: keep-id` for `agents` and
  `x-podman.in_pod: false` (a pod would force one shared user
  namespace).  Docker rejects `keep-id`, so keep both out of
  `docker-compose.yml`.  `devcontainer.json` does not list this file.
- `.devcontainer/devcontainer.json` layers
  `docker-compose.devcontainer.yml` on top, switching to
  `CONTAINER_USER=devcontainer` and `ENVIRONMENT=development`, and
  mounting `/dev/null` over the `/home/user/...` paths inherited from
  the base Compose file.
- The same overlay defines the `docker_builder` and `podman_builder`
  sidecars.  Both are built on `alpine:3.25.1` from
  `.devcontainer/<builder>.Dockerfile`, run `privileged` with
  `cgroup: host` (Podman also gets `/dev/fuse`), and use
  `.devcontainer/builder_entrypoint.sh` as their entrypoint.  The
  entrypoint starts the engine, waits up to 60 seconds for its
  socket, and then sets the socket to mode 0660 with group
  `builders` (GID 2375).  The socket directory is mode 0750.
- Each sidecar's socket lives on its own named volume
  (`docker_builder_socket`, `podman_builder_socket`), which is
  mounted read-only into `agents` at `/run/docker-builder` and
  `/run/podman-builder`.  The `agents` service gets access through
  `group_add: "2375"`, which still works after Dev Container UID/GID
  remapping.  Keep the GID consistent across the Compose file, both
  builder Dockerfiles, and the health checks.
- Engine data lives on the named volumes `docker_builder_data`
  (`/var/lib/docker`) and `podman_builder_data`
  (`/var/lib/containers`), not on the container overlay.  Nested
  overlay mounts fail with `EINVAL` otherwise.  Docker has the
  containerd snapshotter disabled in `/etc/docker/daemon.json`.
  Podman uses the `overlay` driver, `runc`, and `cgroupfs`, and
  needs `iptables` for netavark.
- The health checks verify the socket mode and group (`660:2375`)
  and ping the API with `curl --unix-socket`.  The `agents` service
  depends on both builders with `condition: service_started`, not
  `service_healthy`.  Rootless Podman runs health checks from
  systemd timers, so on a host without systemd (for example Devuan)
  the status stays `starting` forever and podman-compose would never
  start `agents`.  The build tests wait for the sockets themselves.
- The host engine socket is never mounted into any service.
- `docker-compose.tagged.yml` (untracked at the time of writing) runs
  a prebuilt image,
  `${AGENT_CONTAINERS_IMAGE:-agents}:${AGENT_CONTAINERS_TAG:-dev}`,
  instead of building.
- `.hermes/`, `.crush/`, and `.aider.*` in the working tree are runtime
  state of agents run in the container, not project files.

## Documentation standards

All Markdown in this repository and commit-message prose follow the
`document-standards` skill in
`.agents/skills/document-standards/SKILL.md`.  Load it before editing
documentation or composing a commit message.  Key points:

- Two spaces after a full stop.
- Wrap prose at 72 columns (enforced for Markdown by
  `.markdownlint.json` MD013, tables exempt).  Commit subjects have a
  stricter 50-character limit.
- British spelling (for example "flavour", "italicisation").
- Sentences begin with a capital letter; rephrase rather than start
  with a lower-case identifier.
- Avoid unnecessary bold or italics.

`.editorconfig`: 2-space indentation by default, tabs for `*.sh`, LF
line endings, and trailing whitespace preserved in Markdown.

## CHANGELOG and commits

- `CHANGELOG.md` uses `* Added:` / `* Changed:` / `* Fixed:` bullets
  under `## [Unreleased][]`, with agent names as reference links
  (for example `[Cline][]`) defined in a block near the bottom.
  Releases are date-named (`20260904`) and tagged; compare links are
  at the end of the file.  Entries usually say whether a change
  "applies to the root multi-stage image and the standalone `<agent>/`
  build".
- For commit messages in any version-control system, load
  `.agents/skills/vcs-commit-message-standards/SKILL.md` and
  `.agents/skills/vcs-commit-message-attribution/SKILL.md`.
- `.vscode/settings.json` holds a cSpell word list; add new technical
  terms there if they are flagged.

## Before committing

Before making any commit, review the intended changes and update
relevant documentation so that it is in line with those changes.  Leave
unaffected documentation unchanged.

If the project has a changelog, update it automatically for every commit
to describe the changes, following its existing format and conventions.
If no changelog exists, do not create one unless explicitly instructed.

Verify that relevant documentation updates and the update to any
existing changelog are included in the commit, and that unrelated
changes are not.  Keep commit-message attribution separate.
