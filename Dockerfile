FROM ghcr.io/kirodotdev/kirocrew:0.16.1

# KiroCrew's opencode backend refuses any major but the tested 1.x at launch.
# renovate: datasource=npm depName=opencode-ai
ARG OPENCODE_VERSION=1.19.6

USER root
RUN dnf upgrade -y --setopt=install_weak_deps=False \
    && dnf install -y --setopt=install_weak_deps=False \
        awscli-2 ca-certificates curl-minimal git nodejs npm openssh-server xz \
    && printf '[gh-cli]\nname=GitHub CLI\nbaseurl=https://cli.github.com/packages/rpm\ngpgcheck=1\ngpgkey=https://cli.github.com/packages/githubcli-archive-keyring.asc\n' \
        > /etc/yum.repos.d/gh-cli.repo \
    && dnf install -y gh \
    && dnf clean all

RUN npm install -g "opencode-ai@${OPENCODE_VERSION}" \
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

COPY --chmod=755 entrypoint.sh /usr/local/bin/kirocrew-sshd-entrypoint

# Replaces the upstream entrypoint, which it execs after starting sshd.
ENTRYPOINT ["/usr/local/bin/kirocrew-sshd-entrypoint"]
# ENTRYPOINT drops the base image's inherited Cmd, so restate it here.
CMD ["gateway"]

USER kirocrew

# Placeholder, not a credential: kiro-cli whoami exits 0 when set, which satisfies KiroCrew's readiness gate.
ENV KIRO_API_KEY=placeholder-opencode-backend
