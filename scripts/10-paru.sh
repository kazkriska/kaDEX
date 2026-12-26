#!/usr/bin/env bash
# Phase 1: Install paru (AUR helper) if not already installed
set -euo pipefail

# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

log_step "Phase 2/5 — AUR Helper (paru)"

if command -v paru >/dev/null 2>&1; then
    log_ok "paru is already installed ($(paru --version | head -n1))."
    exit 0
fi

log_info "Building and installing paru-bin from AUR..."
if [[ "${DRY_RUN:-0}" -eq 1 ]]; then
    run_cmd git clone https://aur.archlinux.org/paru-bin.git /tmp/kadex-paru-bin
    run_cmd makepkg -si --noconfirm
    exit 0
fi

tmp_dir="$(mktemp -d /tmp/kadex-paru.XXXXXX)"
trap 'rm -rf "$tmp_dir"' EXIT

git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$tmp_dir/paru-bin"
(
    cd "$tmp_dir/paru-bin"
    makepkg -si --noconfirm
)
log_ok "paru installed successfully."
