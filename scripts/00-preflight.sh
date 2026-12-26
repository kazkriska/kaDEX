#!/usr/bin/env bash
# Phase 0: Pre-flight checks & pacman configuration
set -euo pipefail

# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

log_step "Phase 1/5 — Pre-flight checks & Pacman setup"

if [[ ! -f /etc/arch-release ]]; then
    log_err "kaDEX is designed for Arch Linux (/etc/arch-release not found)."
    exit 1
fi

if [[ "$EUID" -eq 0 ]]; then
    log_err "Do not run install.sh as root. Run as your normal user (sudo will be used when needed)."
    exit 1
fi

# Refresh sudo credentials upfront
if [[ "${DRY_RUN:-0}" -eq 0 ]]; then
    sudo -v
fi

# Spice up /etc/pacman.conf (Color, ILoveCandy, VerbosePkgLists, ParallelDownloads, multilib)
if [[ -f /etc/pacman.conf && ! -f /etc/pacman.conf.kadex.bak ]]; then
    log_info "Configuring /etc/pacman.conf (Color, ParallelDownloads=5, multilib)..."
    run_cmd sudo cp /etc/pacman.conf /etc/pacman.conf.kadex.bak
    run_cmd sudo sed -i \
        -e 's/^#Color$/Color\nILoveCandy/' \
        -e 's/^#VerbosePkgLists$/VerbosePkgLists/' \
        -e 's/^#ParallelDownloads.*/ParallelDownloads = 5/' \
        -e '/^#\[multilib\]/,+1 s/^#//' \
        /etc/pacman.conf
else
    log_info "/etc/pacman.conf already configured (backup exists)."
fi

log_info "Updating system & ensuring base-devel + git are installed..."
run_cmd sudo pacman -Syu --needed --noconfirm base-devel git
log_ok "Pre-flight complete."
