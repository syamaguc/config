#!/usr/bin/env bash
# Arch: clean container, regular user and isolated HOME. Never run on a host.
set -euo pipefail
[[ $# == 1 ]] || {
  echo 'Usage: bootstrap.sh /path/to/config.bundle' >&2
  exit 2
}
[[ $(id -u) == 0 && ${BOOTSTRAP_CONTAINER:-} == 1 && -f /.dockerenv ]] || {
  echo 'Refusing outside designated Docker container' >&2
  exit 2
}
bundle=$1
commit=${BOOTSTRAP_COMMIT:?Missing commit SHA}
profile=${BOOTSTRAP_PROFILE:-default}
case $profile in
default | thinkpad) ;;
*)
  echo 'Unknown CI profile' >&2
  exit 2
  ;;
esac
pacman -Syu --noconfirm --needed git sudo make curl ca-certificates inetutils
useradd -m -s /bin/bash tester
printf '%s\n' 'tester ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/tester
chmod 440 /etc/sudoers.d/tester
visudo -cf /etc/sudoers.d/tester
runuser -u tester -- env -i HOME=/home/tester USER=tester LOGNAME=tester \
  PATH=/home/tester/.local/bin:/home/tester/bin:/usr/bin CI=true LANG=C.UTF-8 \
  DOTFILES_CI_ISOLATED=1 GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
  bash -euo pipefail -s -- "$bundle" "$commit" "$profile" <<'USER_SCRIPT'
bundle=$1 commit=$2 profile=$3
cd "$HOME"
git clone "$bundle" config
cd config
git checkout --detach "$commit"
bash scripts/ci/scenario.sh "$profile"
USER_SCRIPT
