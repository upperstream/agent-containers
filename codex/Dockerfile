ARG CONTAINER_USER=user                 # 'user'
ARG ENVIRONMENT=production              # 'development' or 'production'
ARG NANO_CLASSIC_KEYBINDINGS            # 'yes', default to 'no'
ARG CODEX_RELEASE=0.173.0               # 'latest' or '0.142.5'
ARG CODEX_HOME=/usr/local/codex         # Codex CLI install location
ARG CODEX_INSTALL_DIR=/usr/local/bin    # Codex executable location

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

FROM builder_base AS codex_builder
ARG CODEX_RELEASE       # derived from global default
ARG CODEX_HOME          # derived from global default
ARG CODEX_INSTALL_DIR   # derived from global default

RUN echo "CODEX_RELEASE=\"$CODEX_RELEASE\""
RUN curl -fsSL https://chatgpt.com/codex/install.sh > codex_installer.sh
RUN CODEX_NON_INTERACTIVE=1 sh codex_installer.sh

FROM container_base AS production
ARG CONTAINER_USER  # derived from global default

COPY --from=codex_builder /usr/local/codex /usr/local/codex

RUN ln -s /usr/local/codex/packages/standalone/current/bin/codex /usr/local/bin/codex && \
  apt-get update && \
  apt-get install -y --no-install-recommends bubblewrap ca-certificates curl procps && \
  apt-get clean && \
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
