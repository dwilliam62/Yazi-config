#!/usr/bin/env bash
#
# Install Yazi and deploy this configuration.
#
# Supports Arch, Debian, Ubuntu, Fedora and Gentoo. Where the repositories do
# not carry yazi, the official static release binary goes into /usr/local/bin.

set -Eeuo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${YAZI_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/yazi}"

# Everything that makes up the config; README, LICENSE and assets stay in the repo.
CONFIG_ITEMS=(init.lua keymap.toml theme.toml yazi.toml package.toml flavors plugins)

RED='' GREEN='' YELLOW='' BLUE='' RESET=''
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  RED=$'\033[31m' GREEN=$'\033[32m' YELLOW=$'\033[33m' BLUE=$'\033[34m' RESET=$'\033[0m'
fi

info() { printf '%s==>%s %s\n' "$BLUE" "$RESET" "$*"; }
ok() { printf '%s  ok%s %s\n' "$GREEN" "$RESET" "$*"; }
warn() { printf '%swarn%s %s\n' "$YELLOW" "$RESET" "$*" >&2; }
die() {
  printf '%sfail%s %s\n' "$RED" "$RESET" "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: ./install.sh

Installs yazi when it is missing, copies this configuration to
~/.config/yazi (or $YAZI_CONFIG_HOME), then refreshes the plugins with
`ya pkg install` and `ya pkg upgrade`.

Supported distributions:
  Arch (and Arch derivatives)   pacman
  Debian, Ubuntu and derivatives apt
  Fedora                        dnf, with the lihaohong/yazi COPR as fallback
  Gentoo                        GURU app-misc/yazi (live ebuild)

On anything else, or when a repository has no yazi package, the official
release binary is unpacked into /usr/local/bin.

An existing config is backed up to ~/.config/yazi.bak-<timestamp> before it
is replaced. Set NO_COLOR=1 to turn off coloured output.
EOF
}

case "${1:-}" in
-h | --help)
  usage
  exit 0
  ;;
"") ;;
*) die "unknown argument: $1 (try --help)" ;;
esac

SUDO=()
if [ "$(id -u)" -ne 0 ]; then
  command -v sudo >/dev/null 2>&1 || die "sudo is required to install packages"
  SUDO=(sudo)
fi

detect_distro() {
  local osr="${1:-/etc/os-release}" id="" like=""
  if [ -r "$osr" ]; then
    id="$(sed -n 's/^ID=//p' "$osr" | tr -d '"' | head -n1)"
    like="$(sed -n 's/^ID_LIKE=//p' "$osr" | tr -d '"' | head -n1)"
  fi

  case "$id" in
  arch | archarm | manjaro | endeavouros | cachyos) echo arch ;;
  debian | ubuntu | linuxmint | pop | elementary | zorin | kali) echo debian ;;
  fedora) echo fedora ;;
  gentoo | funtoo) echo gentoo ;;
  *)
    case " $like " in
    *" arch "*) echo arch ;;
    *" debian "* | *" ubuntu "*) echo debian ;;
    *" fedora "*) echo fedora ;;
    *" gentoo "*) echo gentoo ;;
    *) echo unknown ;;
    esac
    ;;
  esac
}

yazi_version() {
  yazi --version 2>/dev/null | awk '/Version/ {print $2; exit}' || true
}

version_ge() {
  [ -n "$1" ] && [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]
}

install_from_release() {
  local arch name tmp
  case "$(uname -m)" in
  x86_64 | amd64) arch=x86_64 ;;
  aarch64 | arm64) arch=aarch64 ;;
  *) die "no prebuilt yazi for $(uname -m); build it with cargo or use your package manager" ;;
  esac

  command -v curl >/dev/null 2>&1 || die "curl is required to download yazi"
  command -v unzip >/dev/null 2>&1 || die "unzip is required to unpack yazi"

  name="yazi-${arch}-unknown-linux-gnu"
  tmp="$(mktemp -d)"
  info "downloading ${name}.zip (latest release)"
  if ! curl -fL --retry 3 --proto '=https' -o "$tmp/$name.zip" \
    "https://github.com/sxyazi/yazi/releases/latest/download/${name}.zip"; then
    rm -rf "$tmp"
    die "download failed"
  fi
  unzip -q "$tmp/$name.zip" -d "$tmp" || {
    rm -rf "$tmp"
    die "could not unpack $name.zip"
  }
  "${SUDO[@]}" install -Dm755 "$tmp/$name/yazi" /usr/local/bin/yazi
  "${SUDO[@]}" install -Dm755 "$tmp/$name/ya" /usr/local/bin/ya
  rm -rf "$tmp"
  ok "installed yazi and ya into /usr/local/bin"
}

install_arch() {
  info "installing yazi with pacman"
  "${SUDO[@]}" pacman -S --needed --noconfirm yazi && return 0
  warn "pacman could not find yazi; refreshing the package databases"
  "${SUDO[@]}" pacman -Sy --needed --noconfirm yazi
}

install_debian() {
  info "refreshing apt package lists"
  "${SUDO[@]}" apt-get update -qq || warn "apt-get update failed; using the cached lists"
  if ! apt-cache show yazi >/dev/null 2>&1; then
    warn "yazi is not in the configured apt repositories"
    install_from_release
    return
  fi
  info "installing yazi with apt"
  "${SUDO[@]}" apt-get install -y yazi
}

install_fedora() {
  info "installing yazi with dnf"
  if "${SUDO[@]}" dnf install -y yazi; then
    return 0
  fi
  warn "yazi is not in the enabled Fedora repositories; enabling the lihaohong/yazi COPR"
  "${SUDO[@]}" dnf copr enable -y lihaohong/yazi || die "could not enable lihaohong/yazi"
  "${SUDO[@]}" dnf install -y yazi || install_from_release
}

install_gentoo() {
  local kwfile=/etc/portage/package.accept_keywords

  if ! "${SUDO[@]}" portageq match / app-misc/yazi >/dev/null 2>&1; then
    info "app-misc/yazi lives in the GURU overlay; enabling it"
    if ! "${SUDO[@]}" eselect repository list 2>/dev/null | awk '{print $2}' | grep -qx guru; then
      "${SUDO[@]}" emerge --noreplace --quiet app-eselect/eselect-repository ||
        die "could not install eselect-repository"
      "${SUDO[@]}" eselect repository enable guru || die "could not enable the GURU overlay"
    fi
    "${SUDO[@]}" emaint sync -r guru || die "could not sync the GURU overlay"
  fi

  # The GURU ebuild is a live 9999 ebuild, so accept its ~arch keyword explicitly.
  if [ -d "$kwfile" ] || [ ! -e "$kwfile" ]; then
    "${SUDO[@]}" install -d "$kwfile"
    kwfile="$kwfile/yazi"
  fi
  if ! "${SUDO[@]}" grep -qsF '=app-misc/yazi-9999::guru **' "$kwfile"; then
    printf '%s\n' '=app-misc/yazi-9999::guru **' | "${SUDO[@]}" tee -a "$kwfile" >/dev/null
  fi

  info "emerging app-misc/yazi (live ebuild, needs rustc 1.95 or newer)"
  "${SUDO[@]}" emerge --oneshot app-misc/yazi || {
    warn "the live ebuild did not build; falling back to the release binary"
    install_from_release
  }
}

ensure_yazi() {
  local distro version
  if command -v yazi >/dev/null 2>&1; then
    ok "yazi is already installed ($(yazi_version))"
  else
    distro="$(detect_distro)"
    info "yazi is missing; detected distribution: $distro"
    case "$distro" in
    arch) install_arch ;;
    debian) install_debian ;;
    fedora) install_fedora ;;
    gentoo) install_gentoo ;;
    *)
      warn "unsupported distribution; installing the official release binary"
      install_from_release
      ;;
    esac
  fi

  hash -r
  command -v yazi >/dev/null 2>&1 || die "yazi is still not on PATH"
  version="$(yazi_version)"
  ok "using yazi ${version:-unknown}"
  if [ -n "$version" ] && ! version_ge "$version" 26.8.15; then
    warn "this config expects yazi 26.8.15 or newer (full-border's set option)"
  fi
}

deploy_config() {
  local item backup

  if [ -d "$CONFIG_DIR" ] && [ "$(cd -- "$CONFIG_DIR" && pwd -P)" = "$REPO_DIR" ]; then
    die "$CONFIG_DIR is this clone; run install.sh from a separate checkout"
  fi

  if [ -d "$CONFIG_DIR" ] && [ -n "$(ls -A "$CONFIG_DIR" 2>/dev/null)" ]; then
    backup="${CONFIG_DIR%/}.bak-$(date +%Y%m%d-%H%M%S)"
    cp -a "$CONFIG_DIR" "$backup"
    ok "backed up the previous config to $backup"
  fi

  install -d "$CONFIG_DIR"
  for item in "${CONFIG_ITEMS[@]}"; do
    [ -e "$REPO_DIR/$item" ] || die "missing $item in $REPO_DIR"
    rm -rf "${CONFIG_DIR:?}/$item"
    cp -a "$REPO_DIR/$item" "$CONFIG_DIR/"
  done
  ok "copied ${CONFIG_ITEMS[*]} to $CONFIG_DIR"
}

update_plugins() {
  if ! command -v ya >/dev/null 2>&1; then
    warn "ya is not on PATH; keeping the vendored plugins in $CONFIG_DIR/plugins"
    return
  fi

  info "installing the plugin revisions pinned in package.toml"
  if ! YAZI_CONFIG_HOME="$CONFIG_DIR" ya pkg install; then
    warn "ya pkg install failed; the vendored plugins still work"
    return
  fi

  info "upgrading plugins to their latest revisions"
  if ! YAZI_CONFIG_HOME="$CONFIG_DIR" ya pkg upgrade; then
    warn "ya pkg upgrade failed (offline?); keeping the pinned plugins"
  fi
  ok "plugins refreshed in $CONFIG_DIR/plugins"
}

check_helpers() {
  local helper missing=()
  for helper in fzf rg bat zoxide nvim; do
    command -v "$helper" >/dev/null 2>&1 || missing+=("$helper")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    warn "optional helpers not installed: ${missing[*]} (fg needs fzf and rg; zoxide/nvim back other keys)"
  fi
}

ensure_yazi
deploy_config
update_plugins
check_helpers

ok "done - start yazi to use this config"
