#!/usr/bin/env bash
# ==============================================================================
#  kaDEX — Standalone Arch Linux + Hyprland (Native Lua) Scaffold Installer
# ==============================================================================
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$ROOT_DIR/scripts/lib.sh"

CORE_ONLY=0
DOTFILES_ONLY=0
DRY_RUN=0
NVIM_MODE=""

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

kaDEX — Ground-up Arch Linux + Hyprland (Native Lua) + Static Agency installer.
Designed for a fresh minimal Arch Linux installation.

Options:
  --core-only         Install only core Hyprland desktop packages (skip packages/apps.lst)
  --dotfiles-only     Skip package/system setup; only stow dotfiles & Agency theme
  --nvim=MODE         Pre-select Neovim config: none | basic | full (skips prompt)
  --dry-run           Print every command without modifying the system
  -h, --help          Show this help message
EOF
}

while (( $# > 0 )); do
    case "$1" in
        --core-only)     CORE_ONLY=1 ;;
        --dotfiles-only) DOTFILES_ONLY=1 ;;
        --nvim=*)        NVIM_MODE="${1#*=}" ;;
        --dry-run)       DRY_RUN=1 ;;
        -h|--help)       usage; exit 0 ;;
        *)
            log_err "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
    shift
done

if [[ -n "$NVIM_MODE" && ! "$NVIM_MODE" =~ ^(none|basic|full)$ ]]; then
    log_err "Invalid --nvim mode '$NVIM_MODE'. Expected: none, basic, or full."
    exit 1
fi

export CORE_ONLY DOTFILES_ONLY DRY_RUN NVIM_MODE

printf '%b%b' "$C_BOLD" "$C_BLUE"
cat <<'EOF'
  _         ____  _______  __
 | | ____ _|  _ \| ____\ \/ /
 | |/ / _` | | | |  _|  \  /
 |   < (_| | |_| | |___ /  \
 |_|\_\__,_|____/|_____/_/\_\
EOF
printf '%b' "$C_RESET"
printf '  %bStandalone Arch + Hyprland (Native Lua) · Static Agency · Powersaver ↔ Hypr Mode%b\n' "$C_CYAN" "$C_RESET"

if [[ "$DRY_RUN" -eq 1 ]]; then
    log_warn "DRY-RUN mode enabled — no changes will be written to disk."
fi

if [[ "$DOTFILES_ONLY" -eq 1 ]]; then
    log_info "Running in --dotfiles-only mode."
    "$ROOT_DIR/scripts/40-stow.sh"
else
    "$ROOT_DIR/scripts/00-preflight.sh"
    "$ROOT_DIR/scripts/10-paru.sh"
    "$ROOT_DIR/scripts/20-packages.sh"
    "$ROOT_DIR/scripts/30-system.sh"
    "$ROOT_DIR/scripts/40-stow.sh"
fi

log_step "kaDEX installation finished!"
echo "  Key highlights after reboot:"
echo "    • Login via greetd + tuigreet → uwsm start hyprland-uwsm.desktop"
echo "    • SUPER + /         → Live Hyprland keybind cheat sheet (Rofi)"
echo "    • SUPER + SHIFT + M → Toggle Powersaver ↔ Hypr Mode (live)"
echo "    • CTRL + ALT + DEL  → Rofi Power Menu"
echo ""
echo "  Reboot when ready:  sudo reboot"
