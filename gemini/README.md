# Gemini CLI container

Debian-based image with [Google Gemini
CLI](https://github.com/google-gemini/gemini-cli) (`@google/gemini-cli`)
preinstalled on a bundled Node.js runtime, plus common editor and search
tools (`git`, `ripgrep`, `fd`, `vim`, `nano`, etc.).

The default container user is `user` (override at build time with
`CONTAINER_USER`).  Working directory is `/workspaces`.

---

## Build

From this directory, using the repository root as the build context:

```bash
docker build -t gemini -f Dockerfile ..
```

From the repository root:

```bash
docker build -t gemini -f gemini/Dockerfile .
```

### Build arguments

| Argument                   | Default      | Description                                                   |
|----------------------------|--------------|---------------------------------------------------------------|
| `CONTAINER_USER`           | `user`       | Non-root user created in the image                            |
| `ENVIRONMENT`              | `production` | `production` or `development` (adds `doas`/sudo tooling)      |
| `GEMINI_RELEASE`           | `0.55.1`     | npm tag/version: `latest`, `preview`, `nightly`, or a version |
| `NANO_CLASSIC_KEYBINDINGS` | (unset)      | Set to `yes` for classic nano keybindings                     |
| `NODE_VERSION`             | `v26.13.1`   | Node.js version to install                                    |
| `NPM_VERSION`              | (unset)      | npm version to upgrade/downgrade to                           |

If `NPM_VERSION` is set, npm is changed to that version; otherwise, the
version bundled with Node.js is kept.

Examples (from this directory):

```bash
docker build -t gemini:dev -f Dockerfile \
  --build-arg ENVIRONMENT=development ..
docker build -t gemini:preview -f Dockerfile \
  --build-arg GEMINI_RELEASE=preview ..
```

See the root [README](../README.md#development-image-privileges) for
development-image privilege setup.

---

## Run

To persist Gemini user data and sessions, create an empty state
directory on the host:

```bash
mkdir -p .gemini
```

Mount it at the default container user's Gemini data path:

```bash
docker run --rm -it \
  -v "$PWD:/workspaces/project" \
  -v "$PWD/.gemini:/home/user/.gemini" \
  -w /workspaces/project \
  -e GEMINI_API_KEY \
  gemini gemini
```

Authenticate with a Gemini API key or the CLI's login flow as
documented for your release.  Gemini writes its configuration and
session data to the mounted `.gemini` directory.  Adjust
`/home/user` if you build the image with a different `CONTAINER_USER`.

---

## Image layout

| Path                                                 | Description                              |
|------------------------------------------------------|------------------------------------------|
| `/usr/local/node-<version>/`                         | Bundled Node.js runtime                  |
| `/usr/local/node-<version>/lib/node_modules/@google` | Gemini CLI and related packages          |
| `/usr/local/bin/gemini`                              | Symlink to `gemini-cli/bundle/gemini.js` |
| `/usr/local/bin/*`                                   | Node/npm binaries                        |
| `/workspaces`                                        | Default working directory                |

### Persistence

Prepare and mount a host `.gemini` directory as shown above to persist
configuration, credentials, and session history across runs.

---

## Related

The root `Dockerfile` includes Gemini via multi-stage targets.  This
standalone build avoids the multi-agent graph.  Unlike the incomplete
root `gemini` intermediate stage alone, it copies both Node and the
`@google` modules for a self-contained CLI.
