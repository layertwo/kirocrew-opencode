FROM ghcr.io/kirodotdev/kirocrew:0.15.0

# renovate: datasource=npm depName=@opencode/cli
ARG OPENCODE_VERSION=2.4.6

# renovate: datasource=github-releases depName=layertwo/tunnels
ARG TUNNEL_VERSION=v0.4.0

USER root
RUN dnf upgrade -y --setopt=install_weak_deps=False \
    && dnf install -y --setopt=install_weak_deps=False \
        awscli-2 ca-certificates curl-minimal git nodejs npm openssh-server xz \
    && printf '[gh-cli]\nname=GitHub CLI\nbaseurl=https://cli.github.com/packages/rpm\ngpgcheck=1\ngpgkey=https://cli.github.com/packages/githubcli-archive-keyring.asc\n' \
        > /etc/yum.repos.d/gh-cli.repo \
    && dnf install -y gh \
    && dnf clean all

RUN npm install -g "@opencode/cli@${OPENCODE_VERSION}" \
    && opencode --version

# Upstream moved to AL2023, which has no ffmpeg package.
# shortcut: rolling BtbN "latest" build, pin a dated tag if image bytes must reproduce.
RUN set -eu; f="ffmpeg-n8.1-latest-linux64-gpl-8.1.tar.xz"; \
    base="https://github.com/BtbN/FFmpeg-Builds/releases/download/latest"; \
    cd /tmp && curl -fsSLO "${base}/${f}" && curl -fsSLO "${base}/checksums.sha256" \
    && sha="$(grep " ${f}\$" checksums.sha256)" \
    && printf '%s\n' "${sha}" | sha256sum -c - \
    && tar -xJf "${f}" && install -m 0755 "${f%.tar.xz}/bin/ffmpeg" "${f%.tar.xz}/bin/ffprobe" /usr/local/bin/ \
    && rm -rf "${f}" "${f%.tar.xz}" checksums.sha256 && ffmpeg -version

RUN set -eu; v="${TUNNEL_VERSION#v}"; f="tunnel_${v}_linux_amd64.tar.gz"; \
    base="https://github.com/layertwo/tunnels/releases/download/${TUNNEL_VERSION}"; \
    cd /tmp && curl -fsSLO "${base}/${f}" && curl -fsSLO "${base}/checksums.txt" \
    && grep " ${f}\$" checksums.txt | sha256sum -c - \
    && tar -xzf "${f}" tunnel && install -m 0755 tunnel /usr/local/bin/tunnel \
    && rm -f "${f}" checksums.txt tunnel && tunnel version

USER kirocrew

# Placeholder, not a credential: kiro-cli whoami exits 0 when set, which satisfies KiroCrew's readiness gate.
ENV KIRO_API_KEY=placeholder-opencode-backend
