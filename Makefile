# EDIT HERE: Stow groups and profiles
COMMON = git zsh nvim codex
ADDITIONAL = lazygit tmux alacritty ghostty ranger yazi mise bin
ARCH_LINUX = x i3 polybar picom rofi conky libskk dunst greenclip systemd
MAC_OS = yabai skhd sketchybar karabiner aerospace
THINKPAD = thinkpad
THINKPAD_HOSTNAME = ThinkPad-E14-Gen3
PROFILE ?= auto
MISE ?= $(HOME)/.local/bin/mise
# Optional: pin the mise executable, not the managed runtime versions.
MISE_VERSION ?=
STRICT_DESKTOP ?= 0
FIREFOX_PROFILE ?=
FIREFOX_MODE ?= minimal
FIREFOX_REPLACE ?= 0
export FIREFOX_PROFILE FIREFOX_MODE FIREFOX_REPLACE

# ENGINE
SHELL := /bin/bash
.DEFAULT_GOAL := show
ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
UNAME_S := $(shell uname -s)
UNAME_M := $(shell uname -m)
HOSTNAME := $(shell hostname)
DISTRO := $(shell if test -r /etc/os-release; then . /etc/os-release; printf '%s' "$$ID"; else printf unknown; fi)
PLATFORM := unsupported
ifeq ($(UNAME_S),Linux)
  ifeq ($(DISTRO),arch)
    PLATFORM := arch
    OS_PACKAGES := $(ARCH_LINUX)
  endif
else ifeq ($(UNAME_S),Darwin)
  PLATFORM := macos
  OS_PACKAGES := $(MAC_OS)
  # Homebrew may not yet be on PATH in a non-login shell.
  export PATH := $(HOME)/.local/bin:$(HOME)/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:$(PATH)
endif
ifneq ($(PLATFORM),macos)
  export PATH := $(HOME)/.local/bin:$(HOME)/bin:$(PATH)
endif
ifeq ($(PROFILE),auto)
  ifeq ($(PLATFORM),arch)
    ifeq ($(HOSTNAME),$(THINKPAD_HOSTNAME))
      HOST_PACKAGES := $(THINKPAD)
    endif
  endif
else ifeq ($(PROFILE),thinkpad)
  ifneq ($(PLATFORM),arch)
    $(error PROFILE=thinkpad requires Arch Linux)
  endif
  HOST_PACKAGES := $(THINKPAD)
else ifneq ($(PROFILE),default)
  $(error Unknown PROFILE=$(PROFILE); use auto, default or thinkpad)
endif
STOW_PACKAGES := $(COMMON) $(ADDITIONAL) $(OS_PACKAGES) $(HOST_PACKAGES)
export MISE_VERSION STRICT_DESKTOP
export XDG_CONFIG_HOME ?= $(HOME)/.config
# One wrapper so dry-run, link, restow, unlink and verification share flags.
STOW = bash "$(ROOT)/scripts/stow.sh" "$(ROOT)" "$(HOME)"
.PHONY: show help supported writable bootstrap update install install-optional upgrade-packages plan plan-update link relink unlink fclean setup mise-update runtime-upgrade check test test-contract test-nvim macos-desktop apply-maccy list-firefox apply-firefox status-firefox uninstall-firefox install-alacritty upgrade-alacritty init-fcitx5 apply-fcitx5 status-fcitx5 plan-fcitx5 test-fcitx5
show:
	@printf '%s\n' "OS: $(UNAME_S) / $(DISTRO)" "Architecture: $(UNAME_M)" "Hostname: $(HOSTNAME)" "Platform: $(PLATFORM)" "Profile: $(PROFILE)" "Stow packages: $(STOW_PACKAGES)" "HOME: $(HOME)" "mise: $(MISE)"
help:
	@printf '%s\n' 'make bootstrap         First setup: install, plan, link, Arch SKK init, setup, check' \
	  'make update            Existing setup: plan, install, relink, refresh mise, setup, runtime upgrade, check' \
	  'make plan / plan-update   Preview link / restow' \
	  'make link / relink     Link / restow (no adopt, no forced overwrite)' \
	  'make install          Install manifest packages (Arch: pacman -Syu + required AUR)' \
	  'make install-optional Install optional AUR packages (Arch only; full system update)' \
	  'make upgrade-packages Upgrade managed packages (Arch: official + AUR; Mac: brew bundle)' \
	  'make setup            Ensure mise, install runtimes and plugins' \
	  'make mise-update      Refresh mise executable using official installer' \
	  'make runtime-upgrade  Upgrade runtimes within declared version constraints' \
	  'make check / test     Full environment check / isolated smoke tests' \
	  'make test-contract    Offline Make control-flow tests (mocked commands)' \
	  'make test-nvim        Optional networked Neovim plugin diagnostic (not CI)' \
	  'make apply-maccy      Apply Maccy preferences (local macOS only; macos-desktop alias)' \
	  'make install-alacritty Install official DMG (local macOS only)' \
	  'make upgrade-alacritty Upgrade official DMG (local macOS only)' \
	  'make status-fcitx5    Preview Arch Fcitx5/SKK settings (no writes)' \
	  'make apply-fcitx5     Apply Arch Fcitx5/SKK settings with backup (stop Fcitx5 first)' \
	  'make test-fcitx5      Offline Fcitx5 settings tests' \
	  'make list-firefox     List Firefox profiles' \
	  'make apply-firefox FIREFOX_PROFILE=... [FIREFOX_MODE=safe] [FIREFOX_REPLACE=1]' \
	  'make status-firefox FIREFOX_PROFILE=...' \
	  'make uninstall-firefox FIREFOX_PROFILE=...' \
	  'make unlink           Remove only selected Stow links; fclean is an alias' \
	  'PROFILE=auto|default|thinkpad STRICT_DESKTOP=0|1'
supported:
	@test "$(PLATFORM)" != unsupported || { echo 'Supported bootstrap platforms: Arch Linux and macOS.' >&2; exit 2; }
	@test "$(XDG_CONFIG_HOME)" = "$(HOME)/.config" || { echo 'Stow requires XDG_CONFIG_HOME=$$HOME/.config; migrate explicitly first.' >&2; exit 2; }
writable: supported
	@test "$$(id -u)" != 0 || { echo 'Run Make as a regular user, not root.' >&2; exit 2; }
# Recursive make commands in recipes are deliberately sequential, even with -j.
bootstrap: writable
	+$(MAKE) install
	+$(MAKE) plan
	+$(MAKE) link
ifeq ($(PLATFORM),arch)
	+$(MAKE) init-fcitx5
endif
	+$(MAKE) setup
	+$(MAKE) check
update: writable
	+$(MAKE) plan-update
	+$(MAKE) install
	+$(MAKE) relink
	+$(MAKE) mise-update
	+$(MAKE) setup
	+$(MAKE) runtime-upgrade
	+$(MAKE) check
install: writable
	@bash "$(ROOT)/scripts/packages.sh" install "$(PLATFORM)"
install-optional: writable
	@bash "$(ROOT)/scripts/packages.sh" optional "$(PLATFORM)"
upgrade-packages: writable
	@bash "$(ROOT)/scripts/packages.sh" upgrade "$(PLATFORM)"
plan: supported
	$(STOW) plan $(STOW_PACKAGES)
plan-update: supported
	$(STOW) plan-update $(STOW_PACKAGES)
link: writable
	$(STOW) link $(STOW_PACKAGES)
relink: writable
	$(STOW) relink $(STOW_PACKAGES)
unlink: writable
	$(STOW) unlink $(STOW_PACKAGES)
fclean: unlink
setup: writable
	@bash "$(ROOT)/scripts/setup.sh" setup "$(MISE)"
mise-update: writable
	@bash "$(ROOT)/scripts/setup.sh" update "$(MISE)"
runtime-upgrade: writable
	@bash "$(ROOT)/scripts/setup.sh" runtimes "$(MISE)"
check: supported
	@MISE_BIN="$(MISE)" bash "$(ROOT)/scripts/check.sh" "$(PLATFORM)" $(STOW_PACKAGES)
test: supported
	@MISE_BIN="$(MISE)" bash "$(ROOT)/scripts/tests/run.sh"
test-contract:
	@python3 "$(ROOT)/scripts/tests/bootstrap-contract.py"
test-nvim: supported
	@MISE_BIN="$(MISE)" bash "$(ROOT)/scripts/tests/nvim-smoke.sh"

# App-specific settings: explicit application; only fresh Arch Fcitx5 init in bootstrap.
apply-maccy: writable
	@test "$(PLATFORM)" = macos || { echo "apply-maccy requires macOS." >&2; exit 2; }
	@bash "$(ROOT)/maccy/apply.sh"
macos-desktop: apply-maccy

install-alacritty upgrade-alacritty: writable
	@test "$(PLATFORM)" = macos || { echo "$@ requires macOS." >&2; exit 2; }
	@python3 "$(ROOT)/scripts/alacritty-install.py" $(patsubst %-alacritty,%,$@)

list-firefox: supported
	@bash "$(ROOT)/firefox/install.sh" list
apply-firefox: writable
	@case "$$FIREFOX_REPLACE" in 0) set -- ;; 1) set -- --replace ;; *) echo 'FIREFOX_REPLACE must be 0 or 1.' >&2; exit 2 ;; esac; \
	  bash "$(ROOT)/firefox/install.sh" install --profile "$$FIREFOX_PROFILE" --mode "$$FIREFOX_MODE" "$$@"
status-firefox: supported
	@bash "$(ROOT)/firefox/install.sh" status --profile "$$FIREFOX_PROFILE"
uninstall-firefox: writable
	@bash "$(ROOT)/firefox/install.sh" uninstall --profile "$$FIREFOX_PROFILE"

# Fcitx5 writes its own configuration: copy, do not Stow-link.
init-fcitx5 apply-fcitx5: writable
	@test "$(PLATFORM)" = arch || { echo "$@ requires Arch Linux." >&2; exit 2; }
	@/usr/bin/python3 "$(ROOT)/fcitx5/manage.py" $(patsubst %-fcitx5,%,$@)
status-fcitx5: supported
	@test "$(PLATFORM)" = arch || { echo "$@ requires Arch Linux." >&2; exit 2; }
	@/usr/bin/python3 "$(ROOT)/fcitx5/manage.py" status
plan-fcitx5: status-fcitx5
test-fcitx5:
	@python3 "$(ROOT)/scripts/tests/fcitx5-test.py"
