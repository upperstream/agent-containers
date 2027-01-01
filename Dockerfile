ARG CONTAINER_USER=user                 # 'user'
ARG ENVIRONMENT=production              # 'development' or 'production'
ARG AIDER_VERSION=0.86.2
ARG NANO_CLASSIC_KEYBINDINGS            # 'yes', default to 'no'
ARG NODE_VERSION=v26.13.1
ARG NPM_VERSION=
ARG ANTIGRAVITY_VERSION=1.5.22          # 'latest' or '1.5.22'
ARG CLAUDE_VERSION=2.1.334              # 'latest', 'stable', or a version
ARG CLINE_RELEASE=3.0.76                # 'nightly' or '3.0.76'
ARG CODEX_HOME=/usr/local/codex         # Codex CLI install location
ARG CODEX_INSTALL_DIR=/usr/local/bin    # Codex executable location
ARG CODEX_RELEASE=0.173.0               # 'latest' or '0.142.5'
ARG COPILOT_VERSION=1.0.129             # 'latest', 'prerelease', or 'v0.0.369'
ARG CRUSH_VERSION=v1.2.0                # 'nightly' or 'v0.89.0'
ARG DROID_VERSION=0.209.0               # 'latest' or '0.209.0'
ARG GEMINI_API_VERSION=v0.5.0
ARG GEMINI_RELEASE=0.55.1               # 'latest', 'preview', 'nightly', or '0.55.1'
ARG GROK_CHANNEL
ARG GROK_VERSION=1.0.116                # '1.0.116'
ARG GROK2_CHANNEL
ARG GROK2_VERSION=2.0.25                # '2.0.25'
ARG HERMES_VERSION=v0.23.6                                              # branch (main) or tag (v0.23.6)
ARG HERMES_INSTALL_DIR="/home/${CONTAINER_USER}/.local/hermes-agent"    # Hermes install directory
ARG HERDR_VERSION=0.8.2                 # '0.8.2'
ARG KILO_VERSION=7.8.1                  # '7.8.1'
ARG KIRO_CHANNEL
ARG KIRO_FORCE                          # '--force', defaults to unset
ARG OPENCLAW_VERSION=2026.7.35          # 'latest' or '2026.7.35'
ARG OPENCODE_VERSION=1.18.34            # '1.18.34'
ARG OPENWIKI_VERSION=0.6.1              # 'latest' or '0.6.1'
ARG PI_VERSION=1.0.0                    # 'latest' or '1.0.0'
ARG PROVIDER=all                        # 'pi' or 'all'

FROM debian:trixie-slim AS builder_base
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl libatomic1

FROM builder_base AS node_base
ARG NODE_VERSION    # global default
ARG NPM_VERSION     # global default

RUN apt-get update && \
    apt-get install -y xz-utils
RUN case "$(uname -s)" in \
    Linux) kernel=linux; machine="$(uname -m | sed 's/x86_64/x64/;s/aarch64/arm64/')"; format=xz;; \
    Darwin) kernel=darwin; machine="$(uname -m | sed 's/x86_64/x64/')"; format=gz;; \
    esac && \
    file="$(printf "node-%s-%s-%s.tar.%s" "$NODE_VERSION" "$kernel" "$machine" "$format")" && \
    url="$(printf "https://nodejs.org/dist/%s/%s" "$NODE_VERSION" "$file")" && \
    echo "Node.js package: \"$file\"" && \
    echo "Node.js url:     \"$url\"" && \
    curl -fsSL "$url" > "$file"
RUN echo "TARGETARCH=\"$TARGETARCH\""
RUN tar --xz -C /usr/local -xf "$(echo node-${NODE_VERSION}-*-*.tar.* | tail -n1)"
RUN mv "$(echo /usr/local/node-${NODE_VERSION}-*-* | tail -n1)" /usr/local/node-${NODE_VERSION}
RUN printf 'PATH=$PATH:%s\n' "/usr/local/node-${NODE_VERSION}/bin" >> /root/.bashrc
RUN if [ -n "$NPM_VERSION" ]; then PATH="$PATH:/usr/local/node-${NODE_VERSION}/bin" npm install -g "npm${NPM_VERSION:+@"${NPM_VERSION}"}"; fi

FROM builder_base AS bin_stripper
RUN apt-get install -y binutils

FROM debian:trixie-slim AS container_base
ARG CONTAINER_USER              # global default
ARG NANO_CLASSIC_KEYBINDINGS    # global default

RUN apt-get update && \
    apt-get install -y --no-install-recommends bubblewrap ca-certificates \
      curl emacs-nox fd-find git libatomic1 mg micro nano procps ripgrep vim-nox && \
    apt-get clean && \
    useradd -m "${CONTAINER_USER}" && \
    sed -i 's/^\(    xterm-color|\*-256color\))/\1|\*-ghostty)/' "/home/${CONTAINER_USER}/.bashrc"
RUN <<EOT /bin/sh
    if [ "${NANO_CLASSIC_KEYBINDINGS:-no}" = "yes" ]; then \
        cat <<EOF >"/home/${CONTAINER_USER}/.nanorc"
        bind ^F forward main
        bind ^B back main
        bind M-F formatter main
        bind M-B linter main
EOF
    fi
EOT

FROM builder_base AS uv_base
RUN curl -LsSf https://astral.sh/uv/install.sh | sh
ENV PATH="/root/.local/bin:${PATH}"

FROM uv_base AS aider_builder
ARG AIDER_VERSION   # global default
ARG CONTAINER_USER

RUN mkdir -p "/home/${CONTAINER_USER}" && \
    HOME="/home/${CONTAINER_USER}" uv tool install --force --python python3.12 --with pip "aider-chat@${AIDER_VERSION}"

FROM container_base AS aider
ARG CONTAINER_USER  # global default

COPY --link --from=aider_builder "/home/${CONTAINER_USER}/.local/share/uv" "/home/${CONTAINER_USER}/.local/share/uv"

RUN ln -s "/home/${CONTAINER_USER}/.local/share/uv/tools/aider-chat/bin/aider" /usr/local/bin/aider

FROM builder_base AS agy_builder
ARG ANTIGRAVITY_VERSION             # global default

RUN case "$(uname -m)" in \
        x86_64|amd64) arch=x64 ;; \
        arm64|aarch64) arch=arm64 ;; \
        *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac && \
    if [ -z "${ANTIGRAVITY_VERSION}" ] || [ "${ANTIGRAVITY_VERSION}" = "latest" ]; then \
        url="https://github.com/google-antigravity/antigravity-cli/releases/latest/download/agy_cli_linux_${arch}.tar.gz"; \
    else \
        url="https://github.com/google-antigravity/antigravity-cli/releases/download/${ANTIGRAVITY_VERSION}/agy_cli_linux_${arch}.tar.gz"; \
    fi && \
    curl -fsSL "$url" | tar -xz -C /tmp antigravity && \
    install -Dm0755 /tmp/antigravity /root/.local/bin/agy && \
    rm -f /tmp/antigravity

FROM container_base AS antigravity
ARG CONTAINER_USER  # global default

COPY --link --from=agy_builder /root/.local/bin/agy /usr/local/bin/agy

FROM builder_base AS claude_builder
ARG CLAUDE_VERSION   # global default

RUN curl -fsSL https://claude.ai/install.sh | bash -s "${CLAUDE_VERSION}"
RUN install -Dm0755 "$(readlink -f /root/.local/bin/claude)" /usr/local/bin/claude

FROM container_base AS claude

COPY --link --from=claude_builder /usr/local/bin/claude /usr/local/bin/claude

FROM node_base AS cline_builder
ARG CLINE_RELEASE   # global default
ARG NODE_VERSION    # global default

RUN PATH=$PATH:/usr/local/node-${NODE_VERSION}/bin npm install -g cline${CLINE_RELEASE:+@"$CLINE_RELEASE"}

FROM container_base AS cline
ARG CONTAINER_USER  # global default
ARG NODE_VERSION    # global default

COPY --link --from=node_base /usr/local/node-${NODE_VERSION} /usr/local/node-${NODE_VERSION}
COPY --link --from=cline_builder /usr/local/node-${NODE_VERSION}/lib/node_modules/cline /usr/local/node-${NODE_VERSION}/lib/node_modules/cline

RUN ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/cline/bin/cline" /usr/local/bin/cline && \
    ln -s /usr/local/"node-${NODE_VERSION}"/bin/* /usr/local/bin/

FROM builder_base AS codex_builder
ARG CODEX_RELEASE       # derived from global default
ARG CODEX_HOME          # derived from global default
ARG CODEX_INSTALL_DIR   # derived from global default

RUN echo "CODEX_RELEASE=\"$CODEX_RELEASE\""
RUN curl -fsSL https://chatgpt.com/codex/install.sh > codex_installer.sh
RUN CODEX_NON_INTERACTIVE=1 sh codex_installer.sh

FROM container_base AS codex
ARG CONTAINER_USER  # global default

COPY --link --from=codex_builder /root/.codex "/home/${CONTAINER_USER}/.codex"

RUN mkdir -p "/home/${CONTAINER_USER}/.local/bin" && \
    (cd "/home/${CONTAINER_USER}/.codex/packages/standalone" && \
        ln -s $(readlink current | sed 's!/root/.codex/packages/standalone/!!' && rm current) current) && \
    (cd $(echo "/home/${CONTAINER_USER}"/.codex/tmp/arg0/* | head -n1) && \
        for f in *; do echo ">>>> $f <<<<"; ln -sf "$(printf "../../../%s" "$(readlink "$f" | sed 's!/root/.codex/!!' && rm "$f")")" "$f"; done) && \
    ln -sf "/home/${CONTAINER_USER}/.codex/packages/standalone/current/bin/codex" "/home/${CONTAINER_USER}/.local/bin/" && \
    chown -R "${CONTAINER_USER}:$(id -g ${CONTAINER_USER})" "/home/${CONTAINER_USER}"

FROM builder_base AS copilot_builder
ARG COPILOT_VERSION # global default

RUN curl -fsSL https://gh.io/copilot-install > copilot_installer.sh
RUN VERSION="${COPILOT_VERSION:-latest}" bash copilot_installer.sh

FROM container_base AS copilot
ARG CONTAINER_USER  # global default

COPY --link --from=copilot_builder /usr/local/bin/copilot /usr/local/bin/copilot

FROM builder_base AS crush_builder
ARG CRUSH_VERSION   # global default

RUN ARCH=$(uname -m | sed 's/aarch64/arm64/') && \
    if [ -z "$CRUSH_VERSION" ] || [ "$CRUSH_VERSION" = "nightly" ]; then \
        FILENAME=$(curl -fsSL https://github.com/charmbracelet/crush/releases/download/nightly/checksums.txt | grep "Linux_${ARCH}.tar.gz" | head -n1 | awk '{print $2}'); \
        URL="https://github.com/charmbracelet/crush/releases/download/nightly/${FILENAME}"; \
    else \
        TAG="${CRUSH_VERSION}"; \
        TAG_NO_V=$(echo "$TAG" | sed 's/^v//'); \
        URL="https://github.com/charmbracelet/crush/releases/download/${TAG}/crush_${TAG_NO_V}_Linux_${ARCH}.tar.gz"; \
    fi && \
    curl -fsSL "$URL" -o /root/crush.tar.gz && \
    tar -xzf /root/crush.tar.gz -C /root

FROM container_base AS crush
ARG CONTAINER_USER  # global default

RUN chown -R "${CONTAINER_USER}:$(id -g ${CONTAINER_USER})" "/home/${CONTAINER_USER}" && \
    mkdir -p /usr/local/share/doc/crush /etc/bash_completion_d /usr/share/fish/vendor_completions.d /usr/share/zsh/site-functions /usr/local/share/man/man1

COPY --link --from=crush_builder /root/*/LICENSE.md /usr/local/share/doc/crush/LICENSE.md
COPY --link --from=crush_builder /root/*/README.md /usr/local/share/doc/crush/README.md
COPY --link --from=crush_builder /root/*/completions/crush.bash /etc/bash_completion_d/crush
COPY --link --from=crush_builder /root/*/completions/crush.fish /usr/share/fish/vendor_completions.d/crush.fish
COPY --link --from=crush_builder /root/*/completions/crush.zsh /usr/share/zsh/site-functions/_crush
COPY --link --from=crush_builder /root/*/manpages/crush.1.gz /usr/local/share/man/man1/crush.1.gz
COPY --link --from=crush_builder /root/*/crush /usr/local/bin/crush

FROM builder_base AS cursor_builder
RUN curl https://cursor.com/install -fsS > cursor_installer.sh
RUN bash cursor_installer.sh

FROM container_base AS cursor
ARG CONTAINER_USER  # global default

COPY --link --from=cursor_builder /root/.local/share/cursor-agent/versions "/home/${CONTAINER_USER}/.local/share/cursor-agent/versions"

RUN for f in agent cursor-agent; do \
      ln -s "$(echo /home/${CONTAINER_USER}/.local/share/cursor-agent/versions/*-*/cursor-agent)" /usr/local/bin/"$f"; \
    done

FROM node_base AS droid_builder
ARG DROID_VERSION   # global default
ARG NODE_VERSION    # global default

RUN PATH="$PATH:/usr/local/node-${NODE_VERSION}/bin" npm install -g --ignore-scripts "droid@${DROID_VERSION:-latest}"

FROM container_base AS droid
ARG CONTAINER_USER  # global default
ARG NODE_VERSION    # global default

COPY --link --from=node_base "/usr/local/node-${NODE_VERSION}" "/usr/local/node-${NODE_VERSION}"
COPY --link --from=droid_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/droid" "/usr/local/node-${NODE_VERSION}/lib/node_modules/droid"

RUN ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/droid/bin/droid" /usr/local/bin/droid && \
    ln -s /usr/local/"node-${NODE_VERSION}"/bin/* /usr/local/bin/

FROM builder_base AS gemini_api_builder
ARG GEMINI_API_VERSION  # derived from global default

RUN cd /tmp && \
    curl -fsSL "https://github.com/google-gemini/gemini-api-cli/releases/download/${GEMINI_API_VERSION}/gemini-api_Linux_$(uname -m | sed 's/aarch64/arm64/').tar.gz" | \
    tar -zxf -

FROM node_base AS gemini_builder
ARG GEMINI_RELEASE  # global default
ARG NODE_VERSION    # global default

RUN PATH="$PATH:/usr/local/node-${NODE_VERSION}/bin" npm install -g "@google/gemini-cli@${GEMINI_RELEASE:-latest}"

FROM container_base AS gemini
ARG CONTAINER_USER  # global default
ARG NODE_VERSION    # global default

COPY --link --from=node_base "/usr/local/node-${NODE_VERSION}" "/usr/local/node-${NODE_VERSION}"
COPY --link --from=gemini_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/@google" "/usr/local/node-${NODE_VERSION}/lib/node_modules/@google"

RUN ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/@google/gemini-cli/bundle/gemini.js" /usr/local/bin/gemini && \
    ln -s /usr/local/"node-${NODE_VERSION}"/bin/* /usr/local/bin/
ARG CONTAINER_USER  # global default

FROM builder_base AS grok_builder
ARG GROK_CHANNEL    # global default
ARG GROK_VERSION    # global default

RUN curl -fsSL https://x.ai/cli/install.sh > grok_installer.sh
RUN bash grok_installer.sh "${GROK_VERSION:+"$GROK_VERSION"}"
RUN case "$(uname -s)" in \
    Linux) kernel=linux; machine="$(uname -m)";; \
    Darwin) kernel=darwin; machine="$(uname -m)";; \
    esac && \
    ln -s "/root/.grok/downloads/grok-$kernel-$machine" /root/.grok/downloads/grok

FROM container_base AS grok
ARG CONTAINER_USER  # global default

COPY --link --from=grok_builder /root/.grok "/home/${CONTAINER_USER}/.local/share/grok"
RUN mkdir -p "/home/${CONTAINER_USER}/.grok/" && \
    for f in active_sessions.json active_sessions.lock config.toml; do \
      mv "/home/${CONTAINER_USER}/.local/share/grok/$f" "/home/${CONTAINER_USER}/.grok/"; done && \
    for f in bin completions docs downloads; do \
      ln -s "/home/${CONTAINER_USER}/.local/share/grok/$f" "/home/${CONTAINER_USER}/.grok/"; done && \
    ln -s "/home/${CONTAINER_USER}/.local/share/grok/bin/grok" /usr/local/bin/grok

FROM builder_base AS grok2_builder
ARG GROK2_CHANNEL               # global default
ARG GROK2_VERSION               # global default

RUN apt-get update && \
    apt-get install -y --no-install-recommends zstd
RUN curl -fsSL https://x.ai/cli/unified/install.sh > grok2_installer.sh
RUN GROK_HOME=/root/.grok2 GROK_CHANNEL="${GROK2_CHANNEL:-stable}" \
    bash grok2_installer.sh "${GROK2_VERSION:+"$GROK2_VERSION"}"

FROM container_base AS grok2
ARG CONTAINER_USER  # global default

COPY --link --from=grok2_builder /root/.grok2 "/home/${CONTAINER_USER}/.local/share/grok2"
RUN mkdir -p "/home/${CONTAINER_USER}/.grok2" && \
    mv "/home/${CONTAINER_USER}/.local/share/grok2/config.toml" "/home/${CONTAINER_USER}/.grok2/config.toml" && \
    for f in bin docs downloads; do \
      ln -s "../.local/share/grok2/$f" "/home/${CONTAINER_USER}/.grok2/"; done && \
    cd "/home/${CONTAINER_USER}/.local/share/grok2/bin" && \
    ln -s grok grok2 && \
    ln -s gork gork2 && \
    ln -s agent-host cursor-agent2 && \
    cd /usr/local/bin && \
    ln -s "/home/${CONTAINER_USER}/.grok2/bin/cursor-agent2" cursor-agent2 && \
    ln -s "/home/${CONTAINER_USER}/.grok2/bin/grok2" grok2 && \
    ln -s "/home/${CONTAINER_USER}/.grok2/bin/gork2" gork2 && \
    ln -s grok2 grok && \
    ln -s gork2 gork
ENV GROK_HOME="/home/${CONTAINER_USER}/.grok2"

FROM bin_stripper AS herdr_builder
ARG HERDR_VERSION # global default

RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl patch
COPY --link herdr/herdr_installer.sh.diff herdr_installer.sh.diff
RUN curl -fsSL https://herdr.dev/install.sh > herdr_installer.sh
RUN patch -i herdr_installer.sh.diff herdr_installer.sh
RUN sh herdr_installer.sh "${HERDR_VERSION}"
RUN strip /root/.local/bin/herdr

FROM container_base AS herdr
ARG CONTAINER_USER  # global default

COPY --link --from=herdr_builder /root/.local/bin/herdr /usr/local/bin/herdr

FROM builder_base AS hermes_builder
ARG CONTAINER_USER      # derived from global default
ARG HERMES_INSTALL_DIR  # derived from global default
ARG HERMES_VERSION	# derived from global default

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    build-essential ca-certificates curl ffmpeg git libatomic1 ripgrep xz-utils && \
    useradd -m "${CONTAINER_USER}"

USER "${CONTAINER_USER}"

RUN mkdir -p "${HERMES_INSTALL_DIR%/*}" && \
    cd "${HERMES_INSTALL_DIR%/*}" && \
    git clone --depth 1 --branch ${HERMES_VERSION:=main} https://github.com/NousResearch/hermes-agent.git "${HERMES_INSTALL_DIR}" && \
    bash "${HERMES_INSTALL_DIR}/scripts/install.sh" --skip-setup --skip-browser --skip-computer-use --non-interactive ${HERMES_VERSION:+--commit \
        "$(git -C "${HERMES_INSTALL_DIR}" rev-parse --short "${HERMES_VERSION}"^{commit})"}
ADD ./tools/relpath.sh /tmp/relpath.sh
COPY hermes/relocate.sh hermes/container-launcher.sh /tmp/

RUN sh /tmp/relocate.sh \
        "/home/${CONTAINER_USER}/.hermes" \
        "/home/${CONTAINER_USER}/.local/share/hermes" /tmp/relpath.sh && \
    mkdir -p "/home/${CONTAINER_USER}/.local/share/hermes/launchers" && \
    for f in "/home/${CONTAINER_USER}/.local/bin/"hermes*; do \
        mv "$f" "/home/${CONTAINER_USER}/.local/share/hermes/launchers/" && \
        cp /tmp/container-launcher.sh "$f" && chmod 755 "$f" || exit 1; \
    done

FROM builder_base AS kilo_builder
ARG KILO_VERSION    # global default

RUN curl -fsSL https://kilo.ai/cli/install > kilo_installer.sh
RUN bash kilo_installer.sh ${KILO_VERSION:+--version "$KILO_VERSION"}

FROM container_base AS kilo
ARG CONTAINER_USER  # global default

COPY --link --from=kilo_builder /root/.kilo "/home/${CONTAINER_USER}/.kilo"
RUN ln -s "/home/${CONTAINER_USER}/.kilo/bin/kilo" /usr/local/bin/kilo

FROM bin_stripper AS kiro_builder
ARG KIRO_CHANNEL    # global default
ARG KIRO_FORCE      # global default

RUN apt-get install -y unzip
RUN curl -fsSL https://cli.kiro.dev/install > kiro_installer.sh
RUN bash kiro_installer.sh ${KIRO_FORCE:+--force} ${KIRO_CHANNEL:+--channel "$KIRO_CHANNEL"}
RUN strip /root/.local/bin/kiro-cli*

FROM container_base AS kiro

COPY --link --from=kiro_builder /root/.local/bin/kiro-cli* /usr/local/bin/

FROM node_base AS openclaw_builder
ARG NODE_VERSION      # global default
ARG OPENCLAW_VERSION  # global default

RUN PATH="$PATH:/usr/local/node-${NODE_VERSION}/bin" npm install -g "openclaw@${OPENCLAW_VERSION:-latest}"

FROM container_base AS openclaw
ARG CONTAINER_USER  # global default
ARG NODE_VERSION    # global default

RUN apt-get update && \
    apt-get install -y --no-install-recommends git && \
    apt-get clean && \
    ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/openclaw/openclaw.mjs" /usr/local/bin/openclaw && \
    ln -s /usr/local/"node-${NODE_VERSION}"/bin/* /usr/local/bin/

COPY --link --from=openclaw_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/openclaw" "/usr/local/node-${NODE_VERSION}/lib/node_modules/openclaw"

FROM builder_base AS opencode_builder
ARG OPENCODE_VERSION    # global default

RUN curl -fsSL https://opencode.ai/install > opencode_installer.sh
RUN bash opencode_installer.sh --no-modify-path ${OPENCODE_VERSION:+--version "$OPENCODE_VERSION"}

FROM container_base AS opencode

COPY --link --from=opencode_builder /root/.opencode/bin/opencode /usr/local/bin/opencode

FROM builder_base AS openwiki_builder
ARG NODE_VERSION      # global default
ARG OPENWIKI_VERSION  # global default

RUN apt-get update && \
    apt-get install -y xz-utils
RUN case "$(uname -s)" in \
    Linux) kernel=linux; machine="$(uname -m | sed 's/x86_64/x64/;s/aarch64/arm64/')"; format=xz;; \
    Darwin) kernel=darwin; machine="$(uname -m | sed 's/x86_64/x64/')"; format=gz;; \
    esac && \
    file="$(printf "node-%s-%s-%s.tar.%s" "$NODE_VERSION" "$kernel" "$machine" "$format")" && \
    url="$(printf "https://nodejs.org/dist/%s/%s" "$NODE_VERSION" "$file")" && \
    echo "Node.js package: \"$file\"" && \
    echo "Node.js url:     \"$url\"" && \
    curl -fsSL "$url" > "$file"
RUN echo "TARGETARCH=\"$TARGETARCH\""
RUN tar --xz -C /usr/local -xf "$(echo node-${NODE_VERSION}-*-*.tar.* | tail -n1)"
RUN mv "$(echo /usr/local/node-${NODE_VERSION}-*-* | tail -n1)" /usr/local/node-${NODE_VERSION}
RUN printf 'PATH=$PATH:%s\n' "/usr/local/node-${NODE_VERSION}/bin" >> /root/.bashrc

RUN PATH="$PATH:/usr/local/node-${NODE_VERSION}/bin" npm install -g openwiki@${OPENWIKI_VERSION:-latest}

FROM container_base AS openwiki
ARG NODE_VERSION    # global default

COPY --link --from=openwiki_builder "/usr/local/node-${NODE_VERSION}" "/usr/local/node-${NODE_VERSION}"

RUN ln -s /usr/local/"node-${NODE_VERSION}"/bin/* /usr/local/bin/

FROM node_base AS pi_builder
ARG CONTAINER_USER  # global default
ARG NODE_VERSION    # global default
ARG PI_VERSION      # global default

RUN PATH="$PATH:/usr/local/node-${NODE_VERSION}/bin" npm install -g --ignore-scripts @earendil-works/pi-coding-agent@${PI_VERSION:-latest}

FROM container_base AS pi
ARG CONTAINER_USER  # global default
ARG NODE_VERSION    # global default

COPY --link --from=pi_builder "/usr/local/node-${NODE_VERSION}" "/usr/local/node-${NODE_VERSION}"
COPY --link --from=pi_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/@earendil-works/pi-coding-agent" "/usr/local/node-${NODE_VERSION}/lib/node_modules/@earendil-works/pi-coding-agent"

RUN apt-get update && \
    apt-get install -y --no-install-recommends fd-find ripgrep && \
    apt-get clean && \
    ln -s /usr/local/"node-${NODE_VERSION}"/bin/* /usr/local/bin/ && \
    ln -sf "/usr/local/node-${NODE_VERSION}/lib/node_modules/@earendil-works/pi-coding-agent/dist/cli.js" /usr/local/bin/pi

FROM container_base AS all
ARG CONTAINER_USER  # global default
ARG HERMES_INSTALL_DIR  # derived from global default
ARG NODE_VERSION    # global default

RUN mkdir -p /usr/local/share/doc/crush /etc/bash_completion_d /usr/share/fish/vendor_completions.d /usr/share/zsh/site-functions /usr/local/share/man/man1

COPY --link --from=node_base "/usr/local/node-${NODE_VERSION}" "/usr/local/node-${NODE_VERSION}"

COPY --link --from=aider_builder "/home/${CONTAINER_USER}/.local/share/uv" "/home/${CONTAINER_USER}/.local/share/uv"

COPY --link --from=agy_builder /root/.local/bin/agy /usr/local/bin/agy

COPY --link --from=claude_builder /usr/local/bin/claude /usr/local/bin/claude

COPY --link --from=cline_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/cline" "/usr/local/node-${NODE_VERSION}/lib/node_modules/cline"

COPY --from=codex_builder /usr/local/codex /usr/local/codex

COPY --link --from=copilot_builder /usr/local/bin/copilot /usr/local/bin/copilot

COPY --link --from=crush_builder /root/*/LICENSE.md /usr/local/share/doc/crush/LICENSE.md
COPY --link --from=crush_builder /root/*/README.md /usr/local/share/doc/crush/README.md
COPY --link --from=crush_builder /root/*/completions/crush.bash /etc/bash_completion_d/crush
COPY --link --from=crush_builder /root/*/completions/crush.fish /usr/share/fish/vendor_completions.d/crush.fish
COPY --link --from=crush_builder /root/*/completions/crush.zsh /usr/share/zsh/site-functions/_crush
COPY --link --from=crush_builder /root/*/manpages/crush.1.gz /usr/local/share/man/man1/crush.1.gz
COPY --link --from=crush_builder /root/*/crush /usr/local/bin/crush

COPY --link --from=cursor_builder /root/.local/share/cursor-agent/versions "/home/${CONTAINER_USER}/.local/share/cursor-agent/versions"

COPY --link --from=droid_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/droid" "/usr/local/node-${NODE_VERSION}/lib/node_modules/droid"

COPY --link --from=gemini_api_builder /tmp/gemini-api /usr/local/bin/gemini-api

COPY --link --from=gemini_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/@google" "/usr/local/node-${NODE_VERSION}/lib/node_modules/@google"

COPY --link --from=grok_builder /root/.grok "/home/${CONTAINER_USER}/.local/share/grok"

COPY --link --from=grok2_builder /root/.grok2 "/home/${CONTAINER_USER}/.local/share/grok2"

COPY --link --from=herdr_builder /root/.local/bin/herdr /usr/local/bin/herdr

COPY --link --from=hermes_builder "${HERMES_INSTALL_DIR}" "${HERMES_INSTALL_DIR}"
COPY --link --from=hermes_builder "/home/${CONTAINER_USER}/.hermes" "/home/${CONTAINER_USER}/.hermes"
COPY --link --from=hermes_builder "/home/${CONTAINER_USER}/.local/bin/hermes*" "/home/${CONTAINER_USER}/.local/bin/"
COPY --link --from=hermes_builder "/home/${CONTAINER_USER}/.local/share/uv" "/home/${CONTAINER_USER}/.local/share/uv"
COPY --link --from=hermes_builder "/home/${CONTAINER_USER}/.local/share/hermes" "/home/${CONTAINER_USER}/.local/share/hermes"

COPY --link --from=kilo_builder /root/.kilo "/home/${CONTAINER_USER}/.kilo"

COPY --link --from=kiro_builder /root/.local/bin/kiro-cli* /usr/local/bin/

COPY --link --from=openclaw_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/openclaw" "/usr/local/node-${NODE_VERSION}/lib/node_modules/openclaw"

COPY --link --from=opencode_builder /root/.opencode/bin/opencode /usr/local/bin/opencode

COPY --link --from=openwiki_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/openwiki" "/usr/local/node-${NODE_VERSION}/lib/node_modules/openwiki"

COPY --link --from=pi_builder "/usr/local/node-${NODE_VERSION}/lib/node_modules/@earendil-works/pi-coding-agent" "/usr/local/node-${NODE_VERSION}/lib/node_modules/@earendil-works/pi-coding-agent"

RUN mkdir -p "/home/${CONTAINER_USER}/.grok2" && \
    mv "/home/${CONTAINER_USER}/.local/share/grok2/config.toml" "/home/${CONTAINER_USER}/.grok2/config.toml" && \
    for f in bin docs downloads; do \
      ln -s "../.local/share/grok2/$f" "/home/${CONTAINER_USER}/.grok2/"; done && \
    cd "/home/${CONTAINER_USER}/.local/share/grok2/bin" && \
    ln -s grok grok2 && \
    ln -s gork gork2 && \
    ln -s agent-host cursor-agent2
RUN <<EOT /bin/sh
cat <<'EOF' >/usr/local/bin/grok2
#!/bin/sh
GROK_HOME="\${GROK2_HOME:-\$HOME/.grok2}"
export GROK_HOME
exec "\$GROK_HOME/bin/grok2" "\$@"
EOF
cat <<'EOF' >/usr/local/bin/cursor-agent2
#!/bin/sh
GROK_HOME="\${GROK2_HOME:-\$HOME/.grok2}"
export GROK_HOME
exec "\$GROK_HOME/bin/cursor-agent2" "\$@"
EOF
cat <<'EOF' >/usr/local/bin/gork2
#!/bin/sh
GROK_HOME="\${GROK2_HOME:-\$HOME/.grok2}"
export GROK_HOME
exec "\$GROK_HOME/bin/gork2" "\$@"
EOF
chmod 755 /usr/local/bin/grok2 /usr/local/bin/cursor-agent2 /usr/local/bin/gork2
EOT

ADD ./tools/relpath.sh /tmp/relpath.sh

RUN mkdir -p "/home/${CONTAINER_USER}/.config" \
      "/home/${CONTAINER_USER}/.local/bin" && \
    ln -s /usr/local/"node-${NODE_VERSION}"/bin/* /usr/local/bin/ && \
    ln -s "/home/${CONTAINER_USER}/.local/share/uv/tools/aider-chat/bin/aider" /usr/local/bin/aider && \
    ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/cline/bin/cline" /usr/local/bin/cline && \
    ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/droid/bin/droid" /usr/local/bin/droid && \
    ln -s /usr/local/codex/packages/standalone/current/bin/codex /usr/local/bin/codex && \
    ln -s "$(echo /home/${CONTAINER_USER}/.local/share/cursor-agent/versions/*-*/cursor-agent)" /usr/local/bin/cursor-agent && \
    ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/@google/gemini-cli/bundle/gemini.js" /usr/local/bin/gemini && \
    mkdir -p "/home/${CONTAINER_USER}/.grok/" && \
    for f in active_sessions.json active_sessions.lock config.toml; do \
      mv "/home/${CONTAINER_USER}/.local/share/grok/$f" "/home/${CONTAINER_USER}/.grok/"; done && \
    for f in bin completions docs downloads; do \
      ln -s "/home/${CONTAINER_USER}/.local/share/grok/$f" "/home/${CONTAINER_USER}/.grok/"; done && \
    ln -s "/home/${CONTAINER_USER}/.local/share/grok/bin/grok" /usr/local/bin/grok && \
    ln -s "/home/${CONTAINER_USER}/.kilo/bin/kilo" /usr/local/bin/kilo && \
    mkdir -p "/home/${CONTAINER_USER}/.local/share" && \
    ln -s /mnt/kilo/share/kilo "/home/${CONTAINER_USER}/.local/share/" && \
    mkdir -p "/home/${CONTAINER_USER}/.local/state" && \
    for f in kilo kilo-sandbox-policy; do \
      ln -s "/mnt/kilo/state/$f" "/home/${CONTAINER_USER}/.local/state/"; done && \
    ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/openclaw/openclaw.mjs" /usr/local/bin/openclaw && \
    ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/openwiki/dist/cli/cli.js" /usr/local/bin/openwiki && \
    ln -s "/usr/local/node-${NODE_VERSION}/lib/node_modules/@earendil-works/pi-coding-agent/dist/cli.js" /usr/local/bin/pi && \
    printf 'PATH=$PATH:%s\n' "/usr/local/node-${NODE_VERSION}/bin" >> "/home/${CONTAINER_USER}/.bashrc" && \
    for f in $(find "/home/${CONTAINER_USER}/.local/share/uv" -type l); do \
        printf "%s\t%s\n" $f $(readlink $f); \
    done | awk -F'\t' '($2~/^\//) { base = $1; gsub(/\/[^/]*$/, "", base); link=$1; sub(/^.*\//, "", link); cmd = sprintf("cd \"%s\" && rm " link " && ln -sf $(/tmp/relpath.sh -b \"%s\" \"%s\") \"%s\"", base, base, $2, link); exit system(cmd); }' && \
    for f in installs tools; do \
        ln -s "../.local/share/hermes/$f" "/home/${CONTAINER_USER}/.hermes/$f" || exit 1; \
    done && \
    rm /tmp/relpath.sh

FROM "${PROVIDER}" AS production
ARG CONTAINER_USER  # global default

RUN chown -R "${CONTAINER_USER}:$(id -g ${CONTAINER_USER})" "/home/${CONTAINER_USER}"

FROM production AS development
ARG CONTAINER_USER  # global default

RUN usermod -a -G sudo "${CONTAINER_USER}"
RUN rm -f /etc/dpkg/dpkg.cfg.d/docker && \
    rm -f /etc/dpkg/dpkg.cfg.d/01_nodo
RUN apt-get update && \
    apt-get install -y --no-install-recommends binutils docker-buildx \
        docker-cli file opendoas podman-remote tree
RUN echo "permit :sudo" > /etc/doas.conf
RUN doas -C /etc/doas.conf

FROM "${ENVIRONMENT}"
ARG CONTAINER_USER  # global default
ENV EDITOR="${EDITOR}"
ENV GIT_EDITOR="${GIT_EDITOR}"
ENV GROK2_HOME="/home/${CONTAINER_USER}/.grok2"
ENV PATH="/home/${CONTAINER_USER}/.local/bin:${PATH}"
ENV TERM="${TERM}"

WORKDIR /workspaces
USER "${CONTAINER_USER}"

ENTRYPOINT ["/bin/sh", "-c"]
CMD ["bash"]
