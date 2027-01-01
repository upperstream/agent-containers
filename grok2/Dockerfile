ARG CONTAINER_USER=user         # 'user'
ARG ENVIRONMENT=production      # 'development' or 'production'
ARG NANO_CLASSIC_KEYBINDINGS    # 'yes', default to 'no'
ARG GROK2_CHANNEL
ARG GROK2_VERSION=2.0.25        # '2.0.25' or unset for feed latest

FROM debian:trixie-slim AS builder_base
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl

FROM debian:trixie-slim AS container_base
ARG CONTAINER_USER              # global default
ARG NANO_CLASSIC_KEYBINDINGS    # global default

RUN apt-get update && \
    apt-get install -y --no-install-recommends emacs-nox fd-find git mg micro nano ripgrep vim-nox && \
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

FROM builder_base AS grok2_builder
ARG GROK2_CHANNEL               # global default
ARG GROK2_VERSION               # global default

RUN apt-get update && \
    apt-get install -y --no-install-recommends zstd
RUN curl -fsSL https://x.ai/cli/unified/install.sh > grok2_installer.sh
RUN GROK_HOME=/root/.grok2 GROK_CHANNEL="${GROK2_CHANNEL:-stable}" \
    bash grok2_installer.sh "${GROK2_VERSION:+"$GROK2_VERSION"}"

FROM container_base AS production
ARG CONTAINER_USER              # global default

COPY --link --from=grok2_builder /root/.grok2 "/home/${CONTAINER_USER}/.local/share/grok2"
RUN mkdir -p "/home/${CONTAINER_USER}/.grok2" && \
    mv "/home/${CONTAINER_USER}/.local/share/grok2/config.toml" "/home/${CONTAINER_USER}/.grok2/config.toml" && \
    for f in bin docs downloads; do \
      ln -s "../.local/share/grok2/$f" "/home/${CONTAINER_USER}/.grok2/"; done && \
    cd /usr/local/bin && \
    ln -s "/home/${CONTAINER_USER}/.grok2/bin/agent-host" cursor-agent2 && \
    ln -s "/home/${CONTAINER_USER}/.grok2/bin/grok" grok2 && \
    ln -s "/home/${CONTAINER_USER}/.grok2/bin/gork" gork2 && \
    ln -s grok2 grok && \
    ln -s gork2 gork && \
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
ENV GROK_HOME="/home/${CONTAINER_USER}/.grok2"
ENV TERM="${TERM}"

USER "${CONTAINER_USER}"

WORKDIR /workspaces
