# OpenCode stopped publishing the `latest` tag when it moved to v2, so the base
# image is selected by release version. The workflow overrides this with the
# newest stable release; the default is just a known-good fallback for local
# builds.
ARG OPENCODE_VERSION=2.4.5

FROM ghcr.io/anomalyco/opencode:${OPENCODE_VERSION}

USER root

# Pin this deliberately. Bump it in a pull request when you want to upgrade
# OpenHands, so image builds remain reproducible.
ARG OPENHANDS_AGENT_CANVAS_VERSION=1.35.0

RUN apk update \
    && apk add --no-cache \
        bash \
        clang \
        compiler-rt \
        curl \
        docker-cli \
        docker-cli-compose \
        gcc \
        git \
        github-cli \
        libffi-dev \
        make \
        musl-dev \
        nodejs \
        npm \
        openssl-dev \
        # The v2 base image bundles ripgrep inside the OpenCode binary instead
        # of installing it, so install it here to keep `rg` on the PATH.
        ripgrep \
        supervisor \
        zsh \
    && curl -LsSf https://astral.sh/uv/install.sh | sh \
    && export PATH="/root/.local/bin:$PATH" \
    && uv python install 3.14 \
    && npm install --global "@openhands/agent-canvas@${OPENHANDS_AGENT_CANVAS_VERSION}" \
    && agent-canvas --version \
    && uv cache clean \
    && npm cache clean --force \
    && rm -rf /root/.cache/uv /root/.cache/pip /tmp/* \
    && apk cache clean \
    && rm -rf /var/cache/apk/*


ENV PATH="/root/.local/bin:${PATH}"
ENV UV_LINK_MODE=copy
ENV HOME=/root
ENV PROJECTS_PATH=/projects
ENV CC=clang

WORKDIR /projects

COPY docker/supervisord.conf /etc/supervisord.conf
COPY docker/start-services.sh /usr/local/bin/start-services

RUN chmod +x /usr/local/bin/start-services

# OpenCode and OpenHands Agent Canvas, respectively.
EXPOSE 4096 8000

# Override the OpenCode base image's default TUI entrypoint.
ENTRYPOINT ["/usr/local/bin/start-services"]
