# Development container

This directory provides Docker and Podman configurations for working on
this repository in a development container.  Both start the `agents`
service and two sibling builder services, `docker_builder` and
`podman_builder`.  The choice of host engine does not change which
builders are available inside the development container.

## Prerequisites

Run opening commands on the host from the repository root, not inside
an existing development container.

- For Docker, install and start Docker with Docker Compose available.
- For Podman, install Podman and a Compose provider.  The examples below
  use the `podman-compose` executable.  Start the Podman machine first
  on hosts that require one.
- Use an engine version that accepts `COPY --link` in Dockerfiles.
- For VS Code, install the Dev Containers extension.
- For command-line use, install the [Dev Container CLI][cli].  With
  Node.js and npm available, run `npm install -g @devcontainers/cli`.
  Alternatively, use the VS Code command
  `Dev Containers: Install devcontainer CLI`.

The Compose setup runs privileged sibling containers and requires
`/dev/fuse` for the Podman builder; the host or container VM must
support both.  Podman compatibility varies by engine and Compose
provider and is not identical to Docker support.

Review the host-directory mounts in
[`docker-compose.devcontainer.yml`](docker-compose.devcontainer.yml)
before starting.  They expose agent configuration, credentials, and
sessions to the container.  Set the corresponding environment variables
on the host to override their defaults.  Most use `$HOME/.<agent>`;
exceptions include `GROK_HOME` (`$HOME/grok_home`), `GROK2_HOME`
(`$HOME/grok2_home`), `KILO_HOME` (`$HOME/kilo`), and `OPENCODE_HOME`
(`$HOME/opencode_home`).  See the [agent READMEs](../README.md#agents)
for initialisation and persistence requirements; mounting an empty
directory over installed agent files can hide those files.

The overlay mounts agent state under `/home/devcontainer/` and masks
the inherited `/home/user/` agent mounts with `/dev/null` to avoid
conflicts.  Kilo retains its shared mount at `/mnt/kilo`.

For Hermes, the whole `${HERMES_HOME:-$HOME/.hermes}` directory is
mounted at `/home/devcontainer/.hermes`.  The whole inherited
`/home/user/.hermes` mount is masked with `/dev/null`.  This persists
`.env`, `auth.json`, `state.db`, `profiles/`, and other state.  An empty
host directory works without a pre-existing regular `config.yaml`.

Hermes runtime assets stay outside the mount under
`~/.local/share/hermes/{installs,tools}`, alongside the original
launchers in `~/.local/share/hermes/launchers`.  Wrappers in
`~/.local/bin/hermes*` restore missing runtime links in the image user's
`~/.hermes` before launching.  Their installed path anchors the image
home and runtime assets.  They also restore links in the effective data
root selected by `HERMES_HOME`; named profiles share their parent home's
links.  A custom data home does not change installation paths.
Correct absolute or relative links are accepted;
conflicting runtime directories, files, or foreign or dangling links
cause launch to fail with backup and migration instructions.  They are
not overwritten, and configuration, credentials, and sessions are not
changed.  Rebuilding refreshes assets outside the mount; do not copy
runtime directories into it.  See the
[Hermes persistence guide][hermes-state] for existing-home migration.

## Choose a configuration

- Docker: [`docker/devcontainer.json`](docker/devcontainer.json).
  Loads the root `docker-compose.yml` and the shared development
  overlay.
- Podman: [`podman/devcontainer.json`](podman/devcontainer.json).
  Also loads `docker-compose.podman.yml`, which sets
  `userns_mode: keep-id` for `agents` and disables automatic pod
  creation in podman-compose.  These settings preserve the host user's
  identity when accessing bind-mounted files.

Select the host engine executable separately to match the configuration.
Docker does not support `keep-id`; do not use the Podman configuration
with Docker.

Both configurations use the non-root `devcontainer` user and open
`/workspaces/agent-containers`.  They pass through `TERM`, configure
Bash as the VS Code terminal, and run
`git config --global --add safe.directory` for the workspace after
creation.  The shared overlay builds the development image with
`CONTAINER_USER=devcontainer`, `ENVIRONMENT=development`, and
`NANO_CLASSIC_KEYBINDINGS=yes`.

## Open in VS Code

### Docker

1. In local VS Code user settings, leave
   `dev.containers.dockerPath` at its default, `docker`.  Undo any
   Podman-specific engine or Compose path overrides before switching
   back to Docker.
2. Open this repository folder in VS Code.
3. Run `Dev Containers: Reopen in Container` from the Command Palette.
4. When prompted for a configuration, select the one under
   `.devcontainer/docker/`.

### Podman

1. In local VS Code user settings, set
   `dev.containers.dockerPath` to `podman` and
   `dev.containers.dockerComposePath` to `podman-compose`.
2. Open this repository folder in VS Code.
3. Run `Dev Containers: Reopen in Container` from the Command Palette.
4. When prompted for a configuration, select the one under
   `.devcontainer/podman/`.

Both configurations use the display name `agent-containers`; verify the
path.  To switch from a container window, first run
`Dev Containers: Reopen Folder Locally`, then repeat the opening steps
with matching engine settings.

## Open a shell with the Dev Container CLI

The standalone CLI uses `up` to start the environment and `exec` to
enter it.  Pass `--config` for the engine-specific subdirectory.

### Docker CLI workflow

Create or start the environment:

```sh
devcontainer up --workspace-folder . \
  --config .devcontainer/docker/devcontainer.json
```

Enter an interactive Bash shell:

```sh
devcontainer exec --workspace-folder . \
  --config .devcontainer/docker/devcontainer.json bash
```

### Podman CLI workflow

Select both the Podman engine and the Compose provider explicitly:

```sh
devcontainer up --workspace-folder . \
  --config .devcontainer/podman/devcontainer.json \
  --docker-path podman --docker-compose-path podman-compose
```

Enter an interactive Bash shell using the same engine:

```sh
devcontainer exec --workspace-folder . \
  --config .devcontainer/podman/devcontainer.json \
  --docker-path podman --docker-compose-path podman-compose bash
```

Replace `bash` with another container command.  Keep the workspace
folder, configuration, and engine consistent between
`up` and `exec`.  The CLI does not read VS Code's engine path settings.

The CLI installed through VS Code may also provide an `open` command;
the standalone npm CLI does not.  Use the VS Code workflow above when
you want an editor window rather than a terminal session.

## Builder services and tests

The shared overlay starts both builders regardless of the host engine.
The host engine socket is never mounted into `agents`.  Clients inside
`agents` use these sibling services instead:

- Docker: `DOCKER_HOST=unix:///run/docker-builder/docker.sock`.
- Podman: `CONTAINER_HOST=unix:///run/podman-builder/podman.sock`.

Both builders use `alpine:3.24.1` images defined by
[`docker_builder.Dockerfile`](docker_builder.Dockerfile) and
[`podman_builder.Dockerfile`](podman_builder.Dockerfile).  Neither API
listens on TCP.  Each socket directory has its own named volume,
shared only with its builder and mounted read-only into `agents`.
Socket permissions are `0660` with group `builders` (GID 2375);
`agents` receives that supplemental group, independently of UID/GID
remapping.  Read-only socket mounts prevent changing socket files but
do not restrict API commands.

Engine data is retained on the `docker_builder_data` volume at
`/var/lib/docker` and the `podman_builder_data` volume at
`/var/lib/containers`.  Keeping engine data off the container overlay
avoids nested overlay mount failures.  Docker disables its containerd
snapshotter so the legacy graph driver can use overlay2 or fall back to
vfs.  The Podman builder installs iptables for netavark networking.

Run these commands inside `agents`, from the repository root:

```sh
tests/builder_socket_test.sh
tests/docker_build_test.sh
tests/podman_build_test.sh
```

The build tests default to the root Dockerfile and repository root
context.  To test a standalone image, supply its Dockerfile and keep the
same context, for example:

```sh
tests/docker_build_test.sh cline/Dockerfile .
tests/podman_build_test.sh cline/Dockerfile .
```

For Docker Build Cloud, first sign in to Docker and register a cloud
builder with `docker buildx create --driver cloud ORG/BUILDER`.
Then run `tests/docker_build_test.sh --cloud ORG/BUILDER`.  The helper
selects `cloud-ORG-BUILDER` and loads the result into `docker_builder`.

The builders retain internet access for image pulls and builds.  This
setup isolates their APIs from ordinary peer containers, not from the
host administrator.  Both builders remain privileged, and API access
grants full control of their engines.

## Troubleshooting and rebuilding

- If the wrong engine runs, check the local VS Code engine settings or
  the CLI's `--docker-path` and `--docker-compose-path` options.
- If VS Code selects an old configuration, reopen the folder locally
  and choose the engine-specific configuration.  Any legacy
  `.devcontainer/devcontainer.json` file is separate from these two
  configurations.
- Builder health may remain `starting` on rootless Podman hosts without
  systemd, because health checks depend on systemd timers.  The
  `agents` service waits only for the builders to start.  The build
  tests wait up to 30 seconds for their sockets instead.
- For socket permission or connectivity errors, run
  `tests/builder_socket_test.sh` inside `agents`.  It checks both API
  sockets and confirms that the former TCP endpoints are unavailable.
- After configuration changes, use
  `Dev Containers: Rebuild Container` in VS Code.  With the CLI, repeat
  the matching `up` command with `--remove-existing-container` to
  recreate `agents`; add `--build-no-cache` if a fresh image build is
  needed.  Recreating the container loses state not stored in a bind
  mount or named volume.  Existing engine data volumes can be retained.
- For password-authenticated `doas`, follow the
  [development image privilege instructions][privileges].  Set the
  container user's password interactively; do not put it in an image
  or configuration file.

[cli]: https://code.visualstudio.com/docs/devcontainers/devcontainer-cli
[hermes-state]: ../hermes/README.md#persistence-beyond-the-container
[privileges]: ../README.md#development-image-privileges
