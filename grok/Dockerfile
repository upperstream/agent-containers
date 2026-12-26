ARG CONTAINER_USER=user         # 'user'
ARG ENVIRONMENT=production      # 'development' or 'production'
ARG NANO_CLASSIC_KEYBINDINGS    # 'yes', default to 'no'
ARG GROK_CHANNEL
ARG GROK_VERSION=1.0.116        # '1.0.116'

FROM debian:trixie-slim AS builder_base
RUN apt-get update && \
    apt-get install -y ca-certificates curl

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

FROM builder_base AS grok_builder
ARG GROK_CHANNEL                # global default
ARG GROK_VERSION                # global default

RUN curl -fsSL https://x.ai/cli/install.sh > grok_installer.sh
RUN bash grok_installer.sh "${GROK_VERSION:+"$GROK_VERSION"}"
RUN case "$(uname -s)" in \
    Linux) kernel=linux; machine="$(uname -m)";; \
    Darwin) kernel=darwin; machine="$(uname -m)";; \
    esac && \
    ln -s "/root/.grok/downloads/grok-$kernel-$machine" /root/.grok/downloads/grok

FROM container_base AS production
ARG CONTAINER_USER              # global default

COPY --link --from=grok_builder /root/.grok "/home/${CONTAINER_USER}/.local/share/grok"
RUN mkdir -p "/home/${CONTAINER_USER}/.grok/" && \
    for f in active_sessions.json active_sessions.lock config.toml; do \
      mv "/home/${CONTAINER_USER}/.local/share/grok/$f" "/home/${CONTAINER_USER}/.grok/"; done && \
    for f in bin completions docs downloads; do \
      ln -s "/home/${CONTAINER_USER}/.local/share/grok/$f" "/home/${CONTAINER_USER}/.grok/"; done && \
    ln -s "/home/${CONTAINER_USER}/.local/share/grok/bin/grok" /usr/local/bin/grok && \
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
ENV TERM="${TERM}"

USER "${CONTAINER_USER}"

WORKDIR /workspaces
