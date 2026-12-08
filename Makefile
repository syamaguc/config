# =============================================================================
# EDIT HERE: application groups and host profiles
# =============================================================================
COMMON = git zsh nvim
ADDITIONAL = lazygit tmux alacritty ranger mise bin
UBUNTU = regolith3 libskk
ARCH_LINUX = x i3 polybar picom rofi conky libskk dunst greenclip systemd
MAC_OS = yabai skhd sketchybar
THINKPAD = thinkpad
THINKPAD_HOSTNAME = ThinkPad-E14-Gen3

# auto: infer host settings; default: no host-specific settings; thinkpad: explicit
PROFILE ?= auto
MISE ?= $(HOME)/.local/bin/mise

# =============================================================================
# ENGINE: platform detection, shared Stow selection and targets
# =============================================================================
SHELL := /bin/bash
.DEFAULT_GOAL := show
ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
UNAME_S := $(shell uname -s)
UNAME_M := $(shell uname -m)
KERNEL := $(shell uname -r)
HOSTNAME := $(shell hostname)
DISTRO := $(shell if test -r /etc/os-release; then . /etc/os-release; printf '%s' "$$ID"; else printf unknown; fi)
PLATFORM := unsupported

ifeq ($(UNAME_S),Linux)
  ifeq ($(DISTRO),arch)
    PLATFORM := arch
    OS_PACKAGES := $(ARCH_LINUX)
  else ifeq ($(DISTRO),ubuntu)
    PLATFORM := ubuntu
    OS_PACKAGES := $(UBUNTU)
  endif
else ifeq ($(UNAME_S),Darwin)
  PLATFORM := macos
  OS_PACKAGES := $(MAC_OS)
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
STOW := stow --dir="$(ROOT)" --target="$(HOME)"

.PHONY: show help supported install plan link unlink fclean setup check

show:
	@printf '%s\n' "Kernel: $(KERNEL)" "OS: $(UNAME_S)" \
	  "Architecture: $(UNAME_M)" "Hostname: $(HOSTNAME)" \
	  "Distro: $(DISTRO)" "Platform: $(PLATFORM)" "Profile: $(PROFILE)" \
	  "Stow packages: $(STOW_PACKAGES)"

help:
	@printf '%s\n' 'make install  Install platform packages' \
	  'make plan     Preview Stow changes' 'make link     Apply Stow links' \
	  'make setup    Install development runtimes and tools' \
	  'make check    Validate Arch installation' \
	  'make unlink   Remove links for the selected profile' \
	  'PROFILE=auto|default|thinkpad'

supported:
	@test "$(PLATFORM)" != unsupported || { echo "Unsupported platform: $(UNAME_S)/$(DISTRO)" >&2; exit 1; }

install: supported
	@bash "$(ROOT)/scripts/packages.sh" install "$(PLATFORM)"

plan: supported
	$(STOW) --simulate --verbose $(STOW_PACKAGES)

link: supported show
	$(STOW) --verbose $(STOW_PACKAGES)

unlink: supported
	$(STOW) --delete --verbose $(STOW_PACKAGES)

# Compatibility alias: removes only the selected profile's packages.
fclean: unlink

setup: supported
	@test -x "$(MISE)" || (set -o pipefail; curl -fsSL https://mise.run | sh)
	@"$(MISE)" --version
	@"$(MISE)" install
	@"$(MISE)" run common

check: supported
	@MISE_BIN="$(MISE)" bash "$(ROOT)/scripts/check.sh" "$(PLATFORM)" $(STOW_PACKAGES)
