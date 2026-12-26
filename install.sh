#!/usr/bin/env bash
# ==============================================================================
#  kaDEX — Standalone Arch Linux + Hyprland (Native Lua) Scaffold Installer
# ==============================================================================
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$ROOT_DIR/scripts/lib.sh"

ORIG_ARGS=("$@")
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

# Save full stdout + stderr to a timestamped log file in $HOME.
# Uses only bash + coreutils (tee, date), which are always present on minimal Arch.
# Stdin (fd 0) and /dev/tty remain untouched so sudo/chsh password prompts and
# interactive prompts work normally without logging passwords.
LOG_FILE="$HOME/kadex-install-$(date +%Y%m%d_%H%M%S).log"
export KADEX_LOG_FILE="$LOG_FILE"
TEE_PID=""
SUDO_KEEPALIVE_PID=""
LOG_ACTIVE=0

cleanup() {
    local rc=$?
    trap - EXIT
    if [[ -n "$SUDO_KEEPALIVE_PID" ]]; then
        kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
        wait "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    fi
    if [[ "$LOG_ACTIVE" -eq 1 ]]; then
        echo ""
        echo "=============================================================================="
        echo "Finished: $(date -Is 2>/dev/null || date)"
        echo "Exit    : $rc"
        echo "Log file: $LOG_FILE"
        echo "=============================================================================="
        if [[ "$rc" -ne 0 ]]; then
            log_err "kaDEX installation failed (exit code $rc). Full log saved to: $LOG_FILE"
        else
            log_ok "Full install log saved to: $LOG_FILE"
        fi
        # Restore original stdout/stderr so tee gets EOF and flushes completely before exit
        exec 1>&3 2>&4 3>&- 4>&-
        if [[ -n "$TEE_PID" ]]; then
            wait "$TEE_PID" 2>/dev/null || true
        fi
    fi
    exit "$rc"
}
trap cleanup EXIT

if touch "$LOG_FILE" 2>/dev/null; then
    exec 3>&1 4>&2
    if command -v tee >/dev/null 2>&1; then
        exec > >(tee -a "$LOG_FILE") 2>&1
        TEE_PID=$!
    else
        printf '    [warn] tee not found; redirecting all output directly to %s\n' "$LOG_FILE" >&3
        exec >>"$LOG_FILE" 2>&1
    fi
    LOG_ACTIVE=1
    # Re-source lib.sh so color detection reflects the redirected stdout (clean log file)
    # shellcheck source=scripts/lib.sh
    source "$ROOT_DIR/scripts/lib.sh"
    {
        echo "=============================================================================="
        echo "kaDEX Install Log"
        echo "Started : $(date -Is 2>/dev/null || date)"
        echo "Command : $0 ${ORIG_ARGS[*]:-}"
        echo "User    : ${USER:-$(id -un)} (EUID=$EUID)"
        echo "Host    : $(uname -a)"
        echo "Repo    : $ROOT_DIR (commit: $(git -C "$ROOT_DIR" rev-parse --short HEAD 2>/dev/null || echo 'unknown'))"
        echo "Flags   : CORE_ONLY=$CORE_ONLY DOTFILES_ONLY=$DOTFILES_ONLY DRY_RUN=$DRY_RUN NVIM_MODE=${NVIM_MODE:-<prompt>}"
        echo "Log file: $LOG_FILE"
        echo "=============================================================================="
    }
else
    log_warn "Could not create log file at $LOG_FILE; continuing without file logging."
fi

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
    # Authenticate sudo once upfront and keep credentials alive across long builds
    if [[ "$DRY_RUN" -eq 0 && "$EUID" -ne 0 && -f /etc/arch-release ]] && command -v sudo >/dev/null 2>&1; then
        log_info "Authenticating sudo (keepalive active for the duration of the install)..."
        sudo -v
        (
            while true; do
                sleep 60
                sudo -n true 2>/dev/null || exit 0
            done
        ) </dev/null >/dev/null 2>&1 &
        SUDO_KEEPALIVE_PID=$!
    fi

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
