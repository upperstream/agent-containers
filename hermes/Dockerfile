ARG CONTAINER_USER=user                                                 # 'user'
ARG ENVIRONMENT=production                                              # 'development' or 'production'
ARG HERMES_VERSION=v0.23.6                                              # branch (main) or tag (v0.23.6)
ARG HERMES_INSTALL_DIR="/home/${CONTAINER_USER}/.local/hermes-agent"    # Hermes install directory
ARG NANO_CLASSIC_KEYBINDINGS                                            # 'yes', default to 'no'

FROM debian:trixie-slim AS builder_base
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl libatomic1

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

FROM builder_base AS hermes_builder
ARG CONTAINER_USER      # derived from global default
ARG HERMES_INSTALL_DIR  # derived from global default
ARG HERMES_VERSION      # derived from global default

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    build-essential ca-certificates curl ffmpeg git libatomic1 ripgrep xz-utils && \
    useradd -m "${CONTAINER_USER}"

USER "${CONTAINER_USER}"

ADD ./tools/relpath.sh /tmp/relpath.sh

RUN mkdir -p "${HERMES_INSTALL_DIR%/*}" && \
    cd "${HERMES_INSTALL_DIR%/*}" && \
    git clone --depth 1 --branch ${HERMES_VERSION:=main} https://github.com/NousResearch/hermes-agent.git "${HERMES_INSTALL_DIR}" && \
    bash "${HERMES_INSTALL_DIR}/scripts/install.sh" --skip-setup --skip-browser --skip-computer-use --non-interactive ${HERMES_VERSION:+--commit \
        "$(git -C "${HERMES_INSTALL_DIR}" rev-parse --short "${HERMES_VERSION}"^{commit})"}

COPY hermes/relocate.sh hermes/container-launcher.sh /tmp/

RUN sh /tmp/relocate.sh \
        "/home/${CONTAINER_USER}/.hermes" \
        "/home/${CONTAINER_USER}/.local/share/hermes" /tmp/relpath.sh && \
    mkdir -p "/home/${CONTAINER_USER}/.local/share/hermes/launchers" && \
    for f in "/home/${CONTAINER_USER}/.local/bin/"hermes*; do \
        mv "$f" "/home/${CONTAINER_USER}/.local/share/hermes/launchers/" && \
        cp /tmp/container-launcher.sh "$f" && chmod 755 "$f" || exit 1; \
    done

FROM container_base AS production
ARG CONTAINER_USER      # global default
ARG HERMES_INSTALL_DIR  # derived from global default

COPY --link --from=hermes_builder "${HERMES_INSTALL_DIR}" "${HERMES_INSTALL_DIR}"
COPY --link --from=hermes_builder "/home/${CONTAINER_USER}/.hermes" "/home/${CONTAINER_USER}/.hermes"
COPY --link --from=hermes_builder "/home/${CONTAINER_USER}/.local/bin/hermes*" "/home/${CONTAINER_USER}/.local/bin/"
COPY --link --from=hermes_builder "/home/${CONTAINER_USER}/.local/share/uv" "/home/${CONTAINER_USER}/.local/share/uv"
COPY --link --from=hermes_builder "/home/${CONTAINER_USER}/.local/share/hermes" "/home/${CONTAINER_USER}/.local/share/hermes"

ADD ./tools/relpath.sh /tmp/relpath.sh

RUN for f in $(find "/home/${CONTAINER_USER}/.local/share/uv" -type l); do \
        printf "%s\t%s\n" $f $(readlink $f); \
    done | awk -F'\t' '($2~/^\//) { base = $1; gsub(/\/[^/]*$/, "", base); link=$1; sub(/^.*\//, "", link); cmd = sprintf("cd \"%s\" && rm " link " && ln -sf $(/tmp/relpath.sh -b \"%s\" \"%s\") \"%s\"", base, base, $2, link); exit system(cmd); }' && \
    for f in installs tools; do \
        ln -s "../.local/share/hermes/$f" "/home/${CONTAINER_USER}/.hermes/$f" || exit 1; \
    done && \
    rm /tmp/relpath.sh && \
    chown -R "${CONTAINER_USER}:$(id -g ${CONTAINER_USER})" "/home/${CONTAINER_USER}"

FROM production AS development
ARG CONTAINER_USER              # global default

RUN usermod -a -G sudo "${CONTAINER_USER}"
RUN rm -f /etc/dpkg/dpkg.cfg.d/docker && \
    rm -f /etc/dpkg/dpkg.cfg.d/01_nodo
RUN apt-get update && \
    apt-get install -y --no-install-recommends binutils file opendoas tree
RUN echo "permit :sudo" > /etc/doas.conf
RUN doas -C /etc/doas.conf

FROM "${ENVIRONMENT}"
ARG CONTAINER_USER              # global default
ENV EDITOR="${EDITOR}"
ENV GIT_EDITOR="${GIT_EDITOR}"
ENV PATH="/home/${CONTAINER_USER}/.local/bin:${PATH}"
ENV TERM="${TERM}"

USER "${CONTAINER_USER}"

WORKDIR /workspaces
