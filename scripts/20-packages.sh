#!/usr/bin/env bash
# Phase 2: Install core, AUR-core, and optional personal packages
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

log_step "Phase 3/5 — Installing Packages"

failed_pkgs=()

install_paru_list() {
    local label="$1"
    shift
    local pkgs=("$@")

    if (( ${#pkgs[@]} == 0 )); then
        log_info "No packages to install for $label (list is empty)."
        return 0
    fi

    log_info "Installing ${#pkgs[@]} $label via paru..."
    if [[ "${DRY_RUN:-0}" -eq 1 ]]; then
        run_cmd paru -S --needed --noconfirm "${pkgs[@]}"
        return 0
    fi

    if paru -S --needed --noconfirm "${pkgs[@]}"; then
        return 0
    fi

    log_warn "Batch install for $label failed; retrying packages individually so one failure does not abort setup..."
    for pkg in "${pkgs[@]}"; do
        log_info "  Installing $pkg..."
        if ! paru -S --needed --noconfirm "$pkg"; then
            log_warn "  Failed to install '$pkg' (skipping; see log for details)."
            failed_pkgs+=("$pkg")
        fi
    done
}

mapfile -t core_pkgs < <(read_pkg_list "$ROOT_DIR/packages/core.lst")
if (( ${#core_pkgs[@]} > 0 )); then
    log_info "Installing ${#core_pkgs[@]} core official packages via pacman..."
    run_cmd sudo pacman -S --needed --noconfirm "${core_pkgs[@]}"
else
    log_warn "packages/core.lst is empty; skipping official core packages."
fi

mapfile -t aur_core_pkgs < <(read_pkg_list "$ROOT_DIR/packages/aur-core.lst")
install_paru_list "core AUR packages" "${aur_core_pkgs[@]}"

if [[ "${CORE_ONLY:-0}" -eq 1 ]]; then
    log_info "Skipping packages/apps.lst (--core-only enabled)."
else
    mapfile -t app_pkgs < <(read_pkg_list "$ROOT_DIR/packages/apps.lst")
    install_paru_list "personal/optional packages" "${app_pkgs[@]}"
fi

if (( ${#failed_pkgs[@]} > 0 )); then
    log_warn "Package installation completed with ${#failed_pkgs[@]} skipped package(s): ${failed_pkgs[*]}"
    log_warn "You can retry them manually after reboot with: paru -S --needed ${failed_pkgs[*]}"
else
    log_ok "Package installation complete."
fi
