ARG CONTAINER_USER=user         # 'user'
ARG ENVIRONMENT=production      # 'development' or 'production'
ARG NANO_CLASSIC_KEYBINDINGS    # 'yes', default to 'no'
ARG ANTIGRAVITY_VERSION=1.5.22  # 'latest' or '1.5.22'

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

FROM builder_base AS agy_builder
ARG ANTIGRAVITY_VERSION         # global default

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

FROM container_base AS production
ARG CONTAINER_USER  # global default

COPY --link --from=agy_builder /root/.local/bin/agy /usr/local/bin/agy

RUN chown -R "${CONTAINER_USER}:$(id -g ${CONTAINER_USER})" "/home/${CONTAINER_USER}"

FROM production AS development
ARG CONTAINER_USER  # global default

RUN usermod -a -G sudo "${CONTAINER_USER}"
RUN rm -f /etc/dpkg/dpkg.cfg.d/docker && \
    rm -f /etc/dpkg/dpkg.cfg.d/01_nodo
RUN apt-get update && \
    apt-get install -y --no-install-recommends binutils file opendoas tree
RUN echo "permit :sudo" > /etc/doas.conf
RUN doas -C /etc/doas.conf

FROM "${ENVIRONMENT}"
ARG CONTAINER_USER  # global default
ENV EDITOR="${EDITOR}"
ENV GIT_EDITOR="${GIT_EDITOR}"
ENV TERM="${TERM}"

USER "${CONTAINER_USER}"

WORKDIR /workspaces
