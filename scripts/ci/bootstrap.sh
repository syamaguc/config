#!/usr/bin/env bash
# ENGINE: run only inside the disposable Arch CI container, as root.
# User-facing settings: BOOTSTRAP_ROUNDS, BOOTSTRAP_PROFILE (workflow env).
set -euo pipefail

[[ $# == 1 ]] || { echo "Usage: $0 /path/to/config.bundle" >&2; exit 2; }
[[ $(id -u) == 0 && ${BOOTSTRAP_CONTAINER:-} == 1 && -f /.dockerenv ]] || {
    echo 'Refusing to run outside the designated disposable Docker container.' >&2
    exit 2
}
bundle=$1
rounds=${BOOTSTRAP_ROUNDS:-2}
profile=${BOOTSTRAP_PROFILE:-default}
commit=${BOOTSTRAP_COMMIT:?Missing commit SHA}
[[ $rounds =~ ^[1-9][0-9]*$ ]] || { echo 'Invalid BOOTSTRAP_ROUNDS' >&2; exit 2; }

# Install only the prerequisites for cloning and calling Make.
pacman -Syu --noconfirm --needed git sudo make curl ca-certificates
useradd -m -s /bin/bash tester
printf '%s\n' 'tester ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/tester
chmod 440 /etc/sudoers.d/tester
visudo -cf /etc/sudoers.d/tester

# No runner credentials, no host HOME, no interactive shell configuration.
runuser -u tester -- env -i \
    HOME=/home/tester USER=tester LOGNAME=tester \
    PATH=/home/tester/.local/bin:/home/tester/bin:/usr/bin \
    CI=true LANG=C.UTF-8 \
    bash -euo pipefail -s -- "$bundle" "$rounds" "$profile" "$commit" <<'USER_SCRIPT'
bundle=$1 rounds=$2 profile=$3 commit=$4
cd "$HOME"
git clone "$bundle" config
cd config
git checkout --detach "$commit"

make show PROFILE="$profile"

# EDIT HERE only when the bootstrap contract itself changes.
steps=(install link setup check)

for ((round = 1; round <= rounds; round++)); do
    for step in "${steps[@]}"; do
        printf '::group::Round %d/%d - make %s\n' "$round" "$rounds" "$step"
        if make "$step" PROFILE="$profile"; then
            printf '::endgroup::\n'
        else
            status=$?
            printf '::endgroup::\n'
            printf '::error::Round %d: make %s failed (exit %d)\n' "$round" "$step" "$status"
            exit "$status"
        fi
    done
done
printf 'Bootstrap test passed (%s rounds, profile=%s).\n' "$rounds" "$profile"
USER_SCRIPT
