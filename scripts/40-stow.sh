#!/usr/bin/env bash
# Phase 4: Install Agency GTK theme, stow all kaDEX dotfiles, and bootstrap Fisher plugins
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
DOTFILES_DIR="$ROOT_DIR/dotfiles"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

log_step "Phase 5/5 — Stowing kaDEX Dotfiles & Theme Assets"

PACKAGES=(
    hypr
    scripts
    waybar
    rofi
    dunst
    fish
    wezterm
    kitty
    uwsm
    xdg
    theming
)

# 1. Install bundled Agency GTK2/3/4 theme
log_info "Installing Agency GTK theme into ~/.local/share/themes/Agency..."
run_cmd mkdir -p "$HOME/.local/share/themes"
run_cmd cp -a "$ROOT_DIR/assets/themes/Agency" "$HOME/.local/share/themes/"

# 2. Backup any conflicting non-symlink targets before stowing
BACKUP_DIR="$HOME/.kadex-backup-$(date +%Y%m%d_%H%M%S)"
CONFLICT_PATHS=(
    ".config/hypr"
    ".config/waybar"
    ".config/rofi"
    ".config/dunst"
    ".config/fish/config.fish"
    ".config/fish/fish_plugins"
    ".config/wezterm"
    ".config/kitty"
    ".config/uwsm"
    ".config/gtk-3.0/settings.ini"
    ".config/gtk-4.0"
    ".config/qt6ct"
    ".config/Kvantum"
    ".config/autostart/com.onepassword.OnePassword.desktop"
    ".config/mimeapps.list"
    ".config/xdg-terminals.list"
    ".config/electron-flags.conf"
    ".gtkrc-2.0"
)

backed_up=0
for rel in "${CONFLICT_PATHS[@]}"; do
    target="$HOME/$rel"
    if [[ -e "$target" && ! -L "$target" ]]; then
        if [[ "$backed_up" -eq 0 ]]; then
            log_info "Backing up existing configs to $BACKUP_DIR..."
            run_cmd mkdir -p "$BACKUP_DIR"
            backed_up=1
        fi
        run_cmd mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        run_cmd mv "$target" "$BACKUP_DIR/$rel"
    fi
done

# 3. Stow all packages
log_info "Stowing ${#PACKAGES[@]} packages into $HOME..."
for pkg in "${PACKAGES[@]}"; do
    log_info "  stow $pkg"
    if [[ "$pkg" == "fish" ]]; then
        # Use --no-folding so ~/.config/fish/{conf.d,functions,...} stay real directories
        # and 'fisher update' writes plugins into $HOME instead of dirtying the git repo.
        run_cmd stow --no-folding --dir="$DOTFILES_DIR" --target="$HOME" --restow "$pkg"
    else
        run_cmd stow --dir="$DOTFILES_DIR" --target="$HOME" --restow "$pkg"
    fi
done

# Link GTK-4.0 theme directory (-T ensures it replaces the target path rather than nesting inside it)
run_cmd mkdir -p "$HOME/.config"
run_cmd ln -sfnT "$HOME/.local/share/themes/Agency/gtk-4.0" "$HOME/.config/gtk-4.0"

# 4. Optional Neovim Configuration (interactive 3-way prompt unless --nvim=MODE passed)
nvim_choice="${NVIM_MODE:-}"
if [[ -z "$nvim_choice" ]]; then
    echo ""
    log_info "Neovim Configuration Options:"
    echo "      [1] No custom config for nvim (default)"
    echo "      [2] LazyVim + retrobox + QoL (clipboard, 2-space, undofile, scrolloff=8, markdown wrap, fixed contrast)"
    echo "      [3] Full custom config (LazyVim + Copilot, render-markdown, obsidian.nvim, wezterm-types, 13 Mason tools)"
    if [[ -t 0 ]]; then
        read -r -p "    Select an option [1/2/3] (default: 1): " nvim_input
    else
        nvim_input="1"
    fi
    case "${nvim_input:-1}" in
        2) nvim_choice="basic" ;;
        3) nvim_choice="full" ;;
        *) nvim_choice="none" ;;
    esac
fi

case "$nvim_choice" in
    none)
        log_info "Neovim: skipping custom config (option 1 — no custom config)."
        ;;
    basic|full)
        nvim_pkg="nvim-${nvim_choice}"
        other_pkg="$([[ "$nvim_choice" == "basic" ]] && echo "nvim-full" || echo "nvim-basic")"
        log_info "Neovim: applying '$nvim_pkg'..."

        if [[ -e "$HOME/.config/nvim" && ! -L "$HOME/.config/nvim" ]]; then
            if [[ "$backed_up" -eq 0 ]]; then
                log_info "Backing up existing ~/.config/nvim to $BACKUP_DIR..."
                run_cmd mkdir -p "$BACKUP_DIR"
                backed_up=1
            fi
            run_cmd mkdir -p "$BACKUP_DIR/.config"
            run_cmd mv "$HOME/.config/nvim" "$BACKUP_DIR/.config/nvim"
        fi

        # Unstow alternate variant if present, then stow chosen variant
        run_cmd stow --dir="$DOTFILES_DIR" --target="$HOME" --delete "$other_pkg" 2>/dev/null || true
        run_cmd stow --dir="$DOTFILES_DIR" --target="$HOME" --restow "$nvim_pkg"
        ;;
esac

# 5. Enable hyprpolkitagent systemd user unit
if [[ "${DRY_RUN:-0}" -eq 0 ]]; then
    systemctl --user enable hyprpolkitagent.service 2>/dev/null || true
else
    run_cmd systemctl --user enable hyprpolkitagent.service
fi

# 6. Bootstrap Fisher & Fish plugins (catppuccin/fish, nvm.fish, fish-ssh-agent)
if command -v fish >/dev/null 2>&1; then
    log_info "Bootstrapping Fisher & plugins from fish_plugins..."
    if [[ "${DRY_RUN:-0}" -eq 1 ]]; then
        run_cmd fish -c "curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher update"
    else
        fish -c '
            if not functions -q fisher
                curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source
            end
            fisher update
        ' || log_warn "Fisher plugin bootstrap failed (check network); run 'fisher update' inside fish later."
    fi
fi

log_ok "kaDEX dotfiles deployed successfully."
