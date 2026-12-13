#!/bin/sh
# Starts sshd when its config is mounted, then runs the upstream entrypoint.
set -eu

if [ -f /etc/kirocrew-sshd/sshd_config ]; then
    k=/home/kirocrew/.sshd/host_ed25519
    [ -f "$k" ] || { mkdir -p "${k%/*}" && ssh-keygen -q -t ed25519 -N '' -f "$k"; }
    # env -i: a login shell must not inherit the credentials the entrypoint scrubs.
    ( while :; do env -i PATH=/usr/local/bin:/usr/bin:/bin HOME=/home/kirocrew \
        /usr/sbin/sshd -D -e -f /etc/kirocrew-sshd/sshd_config; sleep 30; done ) &
fi

exec /usr/local/bin/kirocrew-entrypoint "$@"
