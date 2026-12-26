#!/usr/bin/env bash
# Phase 2: Install core, AUR-core, and optional personal packages
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

log_step "Phase 3/5 — Installing Packages"

mapfile -t core_pkgs < <(read_pkg_list "$ROOT_DIR/packages/core.lst")
log_info "Installing ${#core_pkgs[@]} core official packages via pacman..."
run_cmd sudo pacman -S --needed --noconfirm "${core_pkgs[@]}"

mapfile -t aur_core_pkgs < <(read_pkg_list "$ROOT_DIR/packages/aur-core.lst")
log_info "Installing ${#aur_core_pkgs[@]} core AUR packages via paru..."
run_cmd paru -S --needed --noconfirm "${aur_core_pkgs[@]}"

if [[ "${CORE_ONLY:-0}" -eq 1 ]]; then
    log_info "Skipping packages/apps.lst (--core-only enabled)."
else
    mapfile -t app_pkgs < <(read_pkg_list "$ROOT_DIR/packages/apps.lst")
    log_info "Installing ${#app_pkgs[@]} personal/optional packages via paru..."
    run_cmd paru -S --needed --noconfirm "${app_pkgs[@]}"
fi

log_ok "Package installation complete."
