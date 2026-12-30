# GitHub Copilot CLI container

Debian Trixie Slim image with [GitHub Copilot CLI][] and common editor,
search, and development tools preinstalled.

Default container user: `user` (override at build time with
`CONTAINER_USER`).  Working directory: `/workspaces`.

[GitHub Copilot CLI]:
https://docs.github.com/en/copilot/how-tos/use-copilot-extensions/use-copilot-cli

---

## Build

Build from this directory, using the repository root as the context:

```bash
docker build -t copilot -f Dockerfile ..
```

Or build from the repository root:

```bash
docker build -t copilot -f copilot/Dockerfile .
```

### Build arguments

- `CONTAINER_USER` defaults to `user`, the non-root user created in the
  image.
- `ENVIRONMENT` defaults to `production`.  It selects either the
  `production` or `development` final image.
- `NANO_CLASSIC_KEYBINDINGS` defaults to `no`.  Set it to `yes` for
  classic nano keybindings.
- `COPILOT_VERSION` defaults to `1.0.129`.  It is passed to the Copilot
  installer.

Examples (from this directory):

```bash
docker build -t copilot:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t copilot:prerelease -f Dockerfile \
  --build-arg COPILOT_VERSION=prerelease ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

To persist Copilot user data and session information after container
removal, create an empty state directory on the host:

```bash
mkdir -p .copilot
```

Mount it at the default container user's Copilot data path:

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -v "$PWD/.copilot:/home/user/.copilot" \
  -w /workspaces/project \
  copilot copilot
```

Authenticate via GitHub device flow or a token, as required by the
Copilot CLI.  Copilot writes authentication and session data to the
mounted `.copilot` directory.  Adjust `/home/user` if you build with a
different `CONTAINER_USER`.

---

## Included software

The production image includes:

- GitHub Copilot CLI at `/usr/local/bin/copilot`
- `emacs-nox`, `mg`, `micro`, `nano`, and `vim-nox`
- `fd-find`, `git`, and `ripgrep`

The image has no entrypoint or default command.  Run `copilot`
explicitly, as in the preceding example.

---

## Related

The monorepo root `Dockerfile` can also include Copilot through
multi-stage targets.  This directory is a standalone build for an image
that contains only the Copilot environment.
