# Changelog

## [Unreleased][]

* Changed:
  * [Hermes Agent][]: Upgrade to version v1.0.0.  Applies to the root
    multi-stage image and the standalone `hermes/` build.

## [20270101][]

* Added:
  * [Grok Build 2][] (unified CLI): Add `grok2_builder` and `PROVIDER=grok2`
    to the root multi-stage image and a standalone `grok2/` Dockerfile
    (default `GROK2_VERSION` `2.0.25`) with `grok2/README.md`.  Keep the
    install bundle under `~/.local/share/grok2` and mutable state under
    `~/.grok2`, with `grok2` and `cursor-agent2` on `PATH`; the `all`
    stage keeps legacy [Grok Build][] on `~/.grok` / `grok` as well.
  * Bind-mount `${GROK2_HOME:-$HOME/grok2_home}` at `~/.grok2` in
    `docker-compose.yml` and
    `.devcontainer/docker-compose.devcontainer.yml` to persist Grok Build 2
    configuration.
  * Add [Gemini API CLI][] (`gemini-api`, version `v0.5.0`, configurable
    via `GEMINI_API_VERSION`) to the root multi-stage `all` image as a
    tool for agents; no standalone image is planned.
  * Bind-mount `${GEMINI_API_HOME:-$HOME/.config/gemini-api}` at
    `~/.config/gemini-api` in `docker-compose.yml` and
    `.devcontainer/docker-compose.devcontainer.yml` to persist
    [Gemini API CLI][] configuration.
  * Add separate Dev Container configurations in `.devcontainer/docker/`
    and `.devcontainer/podman/`.  The Podman configuration also loads
    `docker-compose.podman.yml` to preserve the host user's identity.
  * Add `.devcontainer/README.md` with Docker and Podman opening
    instructions for VS Code and the Dev Container CLI.  Move detailed
    Dev Container documentation there and link it from the root README.
* Changed:
  * [Cursor Agent][]: Add `agent` on `PATH` alongside `cursor-agent`.
    Applies to the root multi-stage `PROVIDER=cursor` stage and the
    standalone `cursor/` build.
  * [Grok Build 2][]: Point the root image's `grok2`, `gork2`, and
    `cursor-agent2` commands at matching `*2` names in `$GROK_HOME/bin`,
    such as `$GROK_HOME/bin/grok2`.  Applies to the root multi-stage
    `PROVIDER=grok2` and `PROVIDER=all` stages.  The standalone
    `grok2/` build keeps the installer names.
  * [Grok Build 2][]: Set the root image's `GROK2_HOME` to
    `/home/${CONTAINER_USER}/.grok2`.  Use it as `GROK_HOME` in the
    `all` stage's wrappers, preserving runtime variable expansion and
    quoted argument forwarding.
  * [Grok Build 2][]: Keep the install bundle under
    `~/.local/share/grok2` and mutable state under `~/.grok2`, with
    `bin`, `docs`, and `downloads` as relative symlinks.  Replace the
    standalone `GROK_HOME` wrappers with `PATH` symlinks and set
    `GROK_HOME` to `~/.grok2`.  The `all` stage keeps wrappers so
    legacy [Grok Build][] can continue to use `~/.grok`.  Applies to
    the root multi-stage image and the standalone `grok2/` build.
  * Move the lexical relative-path helper to `tools/relpath.sh` so all
    standalone builds can use it.  Update the root and standalone
    [Hermes Agent][] Dockerfiles to use the shared path.
  * Use the repository root as the build context for all standalone
    Dockerfiles, including normal and Build Cloud builds in `build.sh`.
    Update build examples and shared helper and patch paths accordingly.
  * [Hermes Agent][]: Skip computer-use installation alongside setup
    and browser installation.  Applies to the root multi-stage `all`
    image and the standalone `hermes/` build.
  * [Hermes Agent][]: Mount the whole home from
    `${HERMES_HOME:-$HOME/.hermes}` in the root and Dev Container
    Compose files, persisting `.env`, `auth.json`, `state.db`,
    `profiles/`, and other state.  Mask the whole inherited
    `/home/user/.hermes` mount with `/dev/null` in the overlay.
    Relocate `installs/` and `tools/` to `~/.local/share/hermes/`,
    with original launchers in its `launchers/` directory.  Wrappers
    in `~/.local/bin/hermes*` restore missing runtime links before
    launching, so empty home mounts need no regular `config.yaml`.
    Anchor the image home and runtime assets from the wrapper's path.
    Restore links in custom `HERMES_HOME` data roots too, with named
    profiles sharing their parent home's links.  Accept correct
    absolute or relative runtime links;
    reject conflicting directories, files, and foreign or dangling
    links with backup and migration instructions, without changing
    configuration, credentials, or sessions.  Rewrite relocated
    runtime links safely with `hermes/relocate.sh` and
    `tools/relpath.sh`.  Add `sh tests/hermes_layout_test.sh` coverage.
    Applies to the root multi-stage `all` image and the standalone
    `hermes/` build.
  * [Grok Build][]: Upgrade to version 1.0.116.  Applies to the root
    multi-stage image and the standalone `grok/` build.
  * [Crush][]: Upgrade to version v1.2.0.  Applies to the root
    multi-stage image and the standalone `crush/` build.
  * [GitHub Copilot CLI][]: Upgrade to version 1.0.129.  Applies to the
    root multi-stage image and the standalone `copilot/` build.
  * Upgrade Alpine Linux for the Docker and Podman builder sidecars to
    version 3.25.1.
  * Set four-space indentation for Dockerfiles in `.editorconfig`.
  * [Hermes Agent][]: Upgrade to version v0.23.6 and run the official
    installer as the container user.  Keep the installation under
    `~/.local/hermes-agent`, selected by `HERMES_INSTALL_DIR`, with
    launchers in `~/.local/bin` and UV runtime files under
    `~/.local/share/uv`.  Applies to the root multi-stage `all` image
    and the standalone `hermes/` build.
    Document the home-based layout and the effect of persistent mounts
    on installation updates.  Clarify that the root Dockerfile has no
    Hermes-only runtime stage.
    Rebuilding refreshes runtime assets outside the mounted home.
    Back up existing homes and named volumes, then move conflicting
    `installs` or `tools` entries aside so wrappers can restore links.
    Do not copy runtime directories into the mounted home.  New named
    volumes seed image state, including relative runtime links.
  * Install `bubblewrap`, `ca-certificates`, `curl`, `libatomic1`, and
    `procps` in the shared runtime base of the root Dockerfile and the
    standalone `hermes/` build.  Keep the Debian `ffmpeg` package in
    the Hermes builder rather than the final runtime image.
  * [Codex CLI][]: Install in `/usr/local/codex` and link the executable
    at `/usr/local/bin/codex`, keeping the installation separate from
    bind-mounted configuration and session data.  Add `procps` to the
    runtime packages.  Applies to the root multi-stage `all` image and
    the standalone `codex/` build.
  * [Codex CLI][]: Upgrade to version 0.173.0.  Applies to the root
    multi-stage image and the standalone `codex/` build.
  * [Claude Code][]: Upgrade to version 2.1.334.  Applies to the root
    multi-stage image and the standalone `claude/` build.
  * [Cline][]: Upgrade to version 3.0.76.  Applies to the root
    multi-stage image and the standalone `cline/` build.
  * Set `CLAUDE_CONFIG_DIR` to the `CLAUDE_HOME` mount point in
    `docker-compose.yml` and
    `.devcontainer/docker-compose.devcontainer.yml`, so that
    [Claude Code][] keeps `.claude.json` in the bind-mounted directory
    shared with the host instead of the container user's home.
    Document this in the root README's Persistence section.
  * [Antigravity CLI][]: Pin to version `1.5.22` by default using
    `ANTIGRAVITY_VERSION` (`latest`, empty, or a release tag),
    downloading the prebuilt Linux release tarball from GitHub
    Releases.  Applies to the root multi-stage image and the standalone
    `antigravity/` build.
  * Shorten the root, agent, and Dev Container READMEs following a Gemma
    review, preserving commands, version pins, and safety guidance.
* Fixed:
  * Fix the `.gitattributes` rule for Dockerfiles (`tet` to `text`) so
    the LF end-of-line attribute applies.
  * [Hermes Agent][]: Convert absolute Hermes-home symlinks to relative
    links and repair a copied UV runtime symlink with the new lexical
    `tools/relpath.sh` helper.  Applies to the root multi-stage
    `all` image and the standalone `hermes/` build.
  * Fix unknown short option handling in `build.sh`: report the option
    and exit with status 2 without building images.  Extend the
    self-test to check that rejection prevents builds, including for
    grouped short options.
  * Fix cloud builder argument parsing in `build.sh` for both
    `--cloud ORG/BUILDER` and `--cloud=ORG/BUILDER`.  Preserve provider
    names and surrounding options, and extend the built-in self-test
    with regression coverage.
  * Correct the `CLINE_HOME` fallback described in `AGENTS.md`: it is
    `$HOME/.cline`, not `$HOME/.claude`.  Note the `GROK_HOME` and
    `KILO_HOME` fallbacks, which do not follow the `$HOME/.<agent>`
    pattern.
  * Start the Dev Container `agents` service once `docker_builder` and
    `podman_builder` have started instead of waiting for them to become
    healthy.  Rootless Podman runs health checks from systemd timers,
    so on hosts without systemd the builders stayed `starting` and
    `agents` never started.  The build tests already wait for the
    builder sockets.
  * Add the Podman-only `userns_mode: keep-id` and
    `x-podman.in_pod: false` settings to a new
    `docker-compose.podman.yml` override, so `docker-compose.yml`
    works with Docker on Linux, macOS, and Windows again.  Podman users
    add the override with `-f`.
  * [Crush][]: Fix the configuration bind mount in
    `docker-compose.yml` and
    `.devcontainer/docker-compose.devcontainer.yml`: mount
    `${CRUSH_GLOBAL_CONFIG:-$HOME/.config/crush}` at `~/.config/crush`
    instead of `${CRUSH_HOME:-$HOME/.crush}` at `~/.crush`, which is
    not where Crush keeps its global configuration.

## [20261125][]

* Added:
  * Add a `--cloud ORG/BUILDER` option to `build.sh` for Docker Build
    Cloud; reject the option when Podman is selected.
  * Add Docker Build Cloud support to
    `tests/docker_build_test.sh` with `--cloud ORG/BUILDER`.
* Changed:
  * Upgrade [Node.js][] to v26.13.1 in the root multi-stage image and
    the standalone `cline/`, `droid/`, `gemini/`, `openclaw/`,
    `openwiki-agent/`, and `pi/` builds.  Install `libatomic1` in builder
    and runtime stages for Node.js 26 on ARM64.
  * Use `COPY --link` for independent copy layers and better build-cache
    reuse in the root, standalone, and Dev Container builder
    Dockerfiles.
  * Define commit-message standards for all version-control systems,
    combining the basic message standard, Conventional Commits 1.0.0
    types, and documentation prose formatting.  Require 50-character
    subjects with a type prefix and a description beginning with a verb
    from the basic standard.  Use component scopes instead of agent-name
    prefixes.
    Add a local skill and update guidance, preserving attribution rules.
    Apply documentation spelling rules to subjects, including verbs.
    Use `Optimize` under the exception for commonly used spellings.
  * Parse `build.sh` options with POSIX `getopts`, including long
    options.  Support grouped short options and `--` to end option
    parsing; require options to precede provider names.
  * Enable Bash colour prompts for Ghostty by accepting `*-ghostty`
    in the container user's `.bashrc`.  Applies to every provider in
    the root multi-stage image and all standalone builds, in both
    `production` and `development` environments.
  * [OpenClaw][]: Upgrade to version 2026.7.35.  Applies to the root
    multi-stage image and the standalone `openclaw/` build.
  * [OpenCode][]:
    * Upgrade to version 1.18.34.  Applies to the root multi-stage image
      and the standalone `opencode/` build.
    * Document retaining share, state, and configuration directories
      beyond the container lifespan.
  * [OpenWiki][]: Upgrade to version 0.6.1.  Applies to the root
    multi-stage image and the standalone `openwiki-agent/` build.
  * [Pi coding agent][]: Upgrade to version 1.0.0.  Applies to the root
    multi-stage image and the standalone `pi/` build.

## [20261026][]

* Added:
  * Add a `docker_builder` service to the Dev Container Compose
    overlay.  It is built from
    `.devcontainer/docker_builder.Dockerfile` on `alpine:3.24.1`
    and runs a Docker daemon that waits for requests from the
    `agents` service.  The host Docker daemon is not mounted into
    `agents`; clients there use `DOCKER_HOST` through a shared Unix
    socket.  Engine data is stored on a named volume at
    `/var/lib/docker`, and the Docker 29 containerd overlayfs
    snapshotter is disabled so nested builds do not fail with
    overlay `EINVAL`.
  * Add `tests/docker_build_test.sh` to build the root Dockerfile from
    inside the `agents` service against that daemon and report whether
    the build succeeds.
  * Add a `podman_builder` service to the Dev Container Compose
    overlay.  It is built from
    `.devcontainer/podman_builder.Dockerfile` on `alpine:3.24.1`
    and runs a Podman API service that waits for requests from the
    `agents` service.  The host container engine is not mounted into
    `agents`; clients there use `CONTAINER_HOST` through a shared Unix
    socket.  Engine data is stored on a named volume at
    `/var/lib/containers` so the kernel overlay driver can be used.
    The image installs iptables so netavark can set up networks for
    build containers.
  * Add `tests/podman_build_test.sh` to build the root Dockerfile from
    inside the `agents` service against that service and report
    whether the build succeeds.
  * Add `AGENTS.md` with guidance for coding agents working in this
    repository.
  * Add a `vcs-commit-message-attribution` agent skill defining
    attribution trailers, including `Assisted-By` for Antigravity and
    Hermes Agent and an exception for Aider's automatic attribution.
* Changed:
  * Use shared SELinux labels (`z`) for the bind mounts in
    `docker-compose.yml` and start the `agents` service in
    `/workspaces/agent-containers`.
  * Require coding agents to review intended changes, update relevant
    documentation and the existing changelog before every commit, and
    keep unrelated changes out of the commit.  Document this workflow
    and link the attribution skill in `README.md`.
  * Preserve the host user's UID and GID with rootless Podman by setting
    `userns_mode: keep-id` for `agents` in `docker-compose.yml`.
    Disable automatic pod creation in podman-compose with
    `x-podman.in_pod: false` so the service can use its own user
    namespace.  Document the Docker compatibility requirement.
  * Upgrade [Node.js][] to v24.22.1 in the root multi-stage image and
    the standalone `cline/`, `droid/`, `gemini/`, `openclaw/`,
    `openwiki-agent/`, and `pi/` builds.
  * Replace the Dev Container builders' TCP API listeners with Unix
    sockets on separate named volumes shared only with `agents`.
    Grant non-root access through supplemental GID 2375, mount socket
    directories read-only into `agents`, and use socket-based health
    checks and build-test defaults.  Add
    `tests/builder_socket_test.sh` to check access and TCP isolation.
  * Require password authentication for `doas` in the `development`
    stages of the root and standalone Dockerfiles.  Document setting or
    replacing the container user's password interactively with
    `docker compose exec` or `docker exec` after the container starts.
  * Install the Docker client (`docker-cli`) and Docker Buildx
    (`docker-buildx`) in the `development` stage of the root
    Dockerfile so that Docker build tests can run inside the `agents`
    service.
  * Install the Podman Remote CLI (`podman-remote`) in the
    `development` stage of the root Dockerfile so that Podman build
    tests can run inside the `agents` service.
  * Allow `tests/docker_build_test.sh` and
    `tests/podman_build_test.sh` to accept optional Dockerfile and
    build-context arguments.  They default to the root `Dockerfile`
    and repository context.
  * [Claude Code][]: Upgrade to version 2.1.283.  Applies to the root
    multi-stage image and the standalone `claude/` build.
  * [Cline][]: Upgrade to version 3.0.65.  Applies to the root
    multi-stage image and the standalone `cline/` build.
  * [Codex CLI][]: Upgrade to version 0.157.1.  Applies to the root
    multi-stage image and the standalone `codex/` build.
  * [GitHub Copilot CLI][]: Upgrade to version 1.0.91.  Applies to the
    root multi-stage image and the standalone `copilot/` build.
  * [Crush][]: Upgrade to version v0.96.1.  Applies to the root multi-
    stage image and the standalone `crush/` build.
  * [Hermes Agent][]:
    * Upgrade to v2026.9.24.
    * Use `scripts/install.sh` from the cloned repository instead of
      fetching the bootstrap script from the web.
  * [Kilo CLI][]: Upgrade to version 7.8.1.  Applies to the root
    multi-stage image and the standalone `kilo/` build.
  * [Kiro CLI][]: Strip and copy all `kiro-cli*` binaries from the
    installer output rather than only `kiro-cli`, so that any
    additional binaries placed alongside `kiro-cli` are included.
    Applies to the root multi-stage image and the standalone `kiro/`
    build.

## [20261004][]

* Added:
  * Add a build script `build.sh` for image creation and tagging.
  * Add a built-in self-test to `build.sh`, run with `build.sh --test`.
* Changed:
  * Crush: Fix syntax error in multi-stage Dockerfile where `RUN` was
    duplicated after `&&`.
  * [Herdr][]:
    * Add a patch for installer script to accept Herdr version number to
      install.
    * Pin version to 0.8.2.
  * OpenClaw: Fix `useradd` error in multi-stage Dockerfile where
    `useradd` was redundantly called in the `openclaw` stage after
    already being performed in `container_base`.
  * Pi coding agent: Use `ln -sf` when linking `pi` CLI binary into
    `/usr/local/bin` to overwrite the existing symlink created from Node
    package bin.
  * Make apt-get update and apt-get install atomic.
  * Change `build.sh` to accept the `-a`/`--all` option for building
    the full provider set; the `all` argument is no longer a valid
    provider name.
  * Update `.editorconfig` to set shell script indentation style.
  * Update the document standard agent skill to add clarification for
    code span length.
  * Update documentation standards for clarity and consistency.
  * Ignore [Aider][] files matching `.aider.*`, and contents of
    [Hermes Agent][] `.hermes/` and [Droid CLI][] `.factory/`
    directories.
  * Clarify in `README.md` that `Dockerfile` defines the complete
    Docker image configuration, while `docker-compose.yml` provides
    an optional Docker Compose convenience wrapper around it.
  * Update `README.md` to explain the roles of
    `.devcontainer/devcontainer.json` and
    `.devcontainer/docker-compose.devcontainer.yml` for VS Code Dev
    Container support.

## [20260904][]

* Changed:
  * Aider
    * Pin version to 0.86.2.  Use [uv][] (`uv tool install`) instead of
      the official `aider.chat/install.sh` script.  Default
      `AIDER_VERSION` is `0.86.2`.  Applies to the root multi-stage
      image and the standalone `aider/` build.
    * Document extracting Aider configuration, per-user data, project
      chat history, input history, and optional repo-map cache files
      from the container before removal when state is not bind-mounted.
  * [Claude Code][]:
    * Use the official `claude.ai/install.sh` one-liner install script
      instead of installing the `claude-code` apt package.
    * Pin version to 2.1.236 via the new `CLAUDE_VERSION` build argument
      (accepts a specific version, or `latest`/`stable` to track a
      release channel).  Applies to the root multi-stage image and the
      standalone `claude/` build.
  * [Cline][]: Pin version to 3.0.60.  The `CLINE_RELEASE` build
    argument now defaults to `3.0.60` (it was previously unset,
    installing the latest release).  Applies to the root multi-stage
    image and the standalone `cline/` build.
  * [Droid CLI][]:
    * Install the `droid` npm package via `npm install -g
      --ignore-scripts` instead of the `app.factory.ai/cli` installer
      script.  The CLI now runs on a bundled Node.js runtime.
    * Add `DROID_VERSION` (default `0.209.0`) to select the `droid`
      package version, and `NODE_VERSION`/`NPM_VERSION` to select the
      bundled Node.js/npm.  Applies to the root multi-stage image and
      the standalone `droid/` build.
    * Do not strip the Bun-compiled executable, preserving its
      embedded application payload.
  * OpenWiki:
    * Pin version to 0.5.0.  The `OPENWIKI_VERSION` build argument now
      defaults to `0.5.0` (it was previously unset, installing the
      latest release).  Applies to the root multi-stage image and the
      standalone `openwiki-agent/` build.
    * Remove the `OPENWIKI_NODE_VERSION` build argument so that OpenWiki
      in the root multi-stage image is built on the shared
      `NODE_VERSION` (v24.20.0) like the other agents.  The standalone
      `openwiki-agent/` build now also defaults `NODE_VERSION` to
      v24.20.0.
  * Pi coding agent: Pin version to 0.84.4.  The `PI_VERSION` build
    argument now defaults to `0.84.4` (it was previously unset,
    installing the latest release).  Applies to the root multi-stage
    image and the standalone `pi/` build.
  * Upgrade [Node.js][] to v24.20.0 in the root multi-stage image and
    the standalone `cline/`, `droid/`, `gemini/`, `openclaw/`,
    `openwiki/`, and `pi/` builds.
  * Remove specifying the npm version in the root multi-stage image and
    the standalone `cline/`, `droid/`, `gemini/`, `openclaw/`,
    `openwiki/`, and `pi/` builds.  Now npm bundled with Node.js is kept
    unless `NPM_VERSION` is explicitly set.

## [20260823][]

* Added:
  * Add an agent skill for documentation standards.
* Changed:
  * [Codex CLI][]:
    * Upgrade to version 0.148.0.
    * Install `bubblewrap`, `ca-certificates`, and `curl` in Codex
      images.
    * Add the container user's `~/.local/bin` directory to the
      image-wide `PATH`, allowing `codex` to be run directly.
  * Crush:
    * Upgrade to v0.87.0.
    * Use precompiled package rather than compiling source code.
  * [Gemini CLI][]:
    * Pin release to version 0.55.1.
    * Document preparing and mounting a `.gemini` state directory to
      persist user data and session information.
  * GitHub Copilot CLI: Upgrade to version 1.0.80
  * [Grok Build][]:
    * Pin version to 1.0.5.
    * Keep the install bundle under `~/.local/share/grok`.  Bind-mount
      a host directory onto `~/.grok` with dangling symlinks to `bin`,
      `completions`, `docs`, and `downloads`.
    * By this change online update is discarded one the container
      exists.
  * [Kilo CLI][]:
    * Pin version to 7.4.23.
    * Do not strip the Bun-compiled executable, preserving its embedded
      application payload.
    * Document mounting a host `kilo` directory at `/mnt/kilo` to retain
      user data, sessions, and sandbox-policy state.
  * OpenClaw: Pin version to 2026.6.34.
  * OpenCode:
    * Pin version to 1.18.21.
    * Do not strip the Bun-compiled executable, preserving its embedded
      application payload.
  * Update documentation standards:
    * Allow a line in GFM table to exceeds the line length limit.
    * Make markdownlint configuration consistent with the
      `document-standards` agent skill.
  * Update `README.md` files in accordance to the latest documentation
    standards.

## [20260817][]

* Changed:
  * Codex CLI:
    * Upgrade to v0.147.0.
    * Keep installed bundle inside `$HOME/.codex` directory.
    * Move `codex` executable into `$HOME/.local/bin` directory, which
      is now included in `PATH` environment variable.
    * Update document.
  * Hermes Agent: Suppress verbose output during installation.
* Fixed:
  * Codex CLI: The following bundled executables were not installed:
    * `codex-code-mode-host`
    * `apply_patch`
    * `applypatch`
    * `codex-execve-wrapper`
    * `codex-linux-sandbox`
  * Hermes Agent: `HERMES_VERSION` did not work for tag name.

## [20260815][]

* Changed
  * Upgrade Hermes Agent to v2026.8.13.
    * Replace `HERMES_COMMIT` with `HERMES_VERSION` for selecting the
      Hermes branch or tag.
    * Remove `HERMES_NODE_VERSION` because Node.js is automatically
      installed by the Hermes installer.
    * Install Hermes and its runtime dependencies through the updated
      source-based installation flow, including `uv` and the CUA driver.
    * Document extracting the preinstalled Hermes home directory before
      mounting it for persistent configuration, credentials, and
      sessions.

## [20260807][]

* Changed
  * Upgrade Hermes Agent to v2026.8.3.
    * Introduce `HERMES_COMMIT` to specify commit hash to install Hermes
      Agent with.
    * Introduce `HERMES_NODE_VERSION` to specify [Node.js][] version for
      Hermes Agent.
    * Use Node.js v22.23.2 for Hermes Agent.

## [20260801][]

* Changed
  * Upgrade [Node.js][] for [OpenWiki][] to v24.18.1.

## [20260731][]

* Added
  * Add Hermes Agent.
* Changed
  * Upgrade Node.js to v24.18.1 mitigating vulnerabilities.  See
    [Node.js v24.18.1 release notes](https://nodejs.org/en/blog/release/v24.18.1)
    for details.
  * Change directory name for OpenWiki from `openwiki` to
    `openwiki-agent` because OpenWiki Repository Mode creates files in
    `openwiki` directory by default.
  * Use Node.js v22.14.0 for OpenWiki in order to properly install
    `better-sqlite3`.

[Aider]: https://aider.chat/
  "Aider - AI Pair Programming in Your Terminal"
[Antigravity CLI]: https://github.com/google-antigravity/antigravity-cli
  "google-antigravity/antigravity-cli"
[Claude Code]: https://claude.com/product/claude-code
  "Claude Code by Anthropic | AI Coding Agent, Terminal, IDE"
[Cline]: https://cline.bot/cli
  "Cline CLI - Coding Agents in Your Terminal and on a Kanban Board"
[Codex CLI]: https://learn.chatgpt.com/docs/codex/cli
  "CLI – Codex | OpenAI Developers"
[Crush]: https://github.com/charmbracelet/crush
  "charmbracelet/crush: Glamourous agentic coding for all 💘"
[Cursor Agent]: https://cursor.com/
  "Cursor"
[Droid CLI]: https://factory.com/product/cli
  "Factory Terminal UI | Interactive AI Agents in Your Terminal"
[Gemini API CLI]: https://github.com/google-gemini/gemini-api-cli
  "google-gemini/gemini-api-cli"
[Gemini CLI]: https://github.com/google-gemini/gemini-cli
  "Google Gemini CLI"
[GitHub Copilot CLI]: https://github.com/features/copilot/cli
  "GitHub Copilot CLI"
[Grok Build]: https://x.ai/build "Grok Build | SpaceXAI"
[Grok Build 2]: https://docs.grok.com/build/whats-new "The new Grok Build CLI | SpaceXSI Docs"
[Herdr]: https://herdr.dev/ "Herdr: the runtime coding agents run on"
[Hermes Agent]: https://hermes-agent.nousresearch.com/
  "Hermes Agent | Nous Research"
[Kilo CLI]: https://kilo.ai/cli
  "Kilo CLI – Open Source CLI Coding Agent"
[Kiro CLI]: https://cli.kiro.dev/ "Kiro CLI"
[OpenClaw]: https://openclaw.ai/ "OpenClaw — Personal AI Assistant"
[OpenCode]: https://opencode.ai/
  "OpenCode | The open source AI coding agent"
[Node.js]: https://nodejs.org/ "Node.js — Run JavaScript Everywhere"
[OpenWiki]: https://github.com/langchain-ai/openwiki
  "langchain-ai/openwiki: OpenWiki is a CLI that writes and maintains agent documentation for your codebase."
[Pi coding agent]: https://pi.dev/ "Pi Coding Agent"
[uv]: https://docs.astral.sh/uv/
  "uv - An extremely fast Python package and project manager"

## [20260711][]

* Initial release.

[Unreleased]: https://github.com/upperstream/agent-containers/compare/20270101...HEAD
[20270101]: https://github.com/upperstream/agent-containers/compare/20261125...20270101
[20261125]: https://github.com/upperstream/agent-containers/compare/20261026...20261125
[20261026]: https://github.com/upperstream/agent-containers/compare/20261004...20261026
[20261004]: https://github.com/upperstream/agent-containers/compare/20260823...20261004
[20260904]: https://github.com/upperstream/agent-containers/compare/20260823...20260904
[20260823]: https://github.com/upperstream/agent-containers/compare/20260817...20260823
[20260817]: https://github.com/upperstream/agent-containers/compare/20260815...20260817
[20260815]: https://github.com/upperstream/agent-containers/compare/20260807...20260815
[20260807]: https://github.com/upperstream/agent-containers/compare/20260801...20260807
[20260801]: https://github.com/upperstream/agent-containers/compare/20260731...20260801
[20260731]: https://github.com/upperstream/agent-containers/compare/20260711...20260731
[20260711]: https://github.com/upperstream/agent-containers/releases/tag/20260711
