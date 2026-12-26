#!/usr/bin/env bash
# Phase 3: System configuration (greetd + tuigreet, systemd services, user dirs, login shell)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

log_step "Phase 4/5 — System Services, greetd & Login Shell"

# 1. Configure greetd + tuigreet -> uwsm start hyprland-uwsm.desktop
log_info "Installing /etc/greetd/config.toml..."
run_cmd sudo install -Dm644 "$ROOT_DIR/system/etc/greetd/config.toml" /etc/greetd/config.toml

# 2. Enable essential system services (enabled for next boot without --now to avoid
#    disrupting active minimal-install networking or failing if Bluetooth hardware is absent)
log_info "Enabling NetworkManager, bluetooth, and greetd..."
run_cmd sudo systemctl enable NetworkManager.service
run_cmd sudo systemctl enable bluetooth.service
run_cmd sudo systemctl disable sddm.service 2>/dev/null || true
run_cmd sudo systemctl enable greetd.service

# 3. Enable optional services if their packages are installed
for svc in docker.service tailscaled.service keyd.service; do
    if grep -q "$svc" <<< "$(systemctl list-unit-files "$svc" --no-legend 2>/dev/null || true)"; then
        log_info "Enabling optional service: $svc"
        run_cmd sudo systemctl enable "$svc"
    fi
done

# Add user to docker group if docker is installed
if getent group docker >/dev/null 2>&1 && ! grep -qw docker <<< "$(id -nG "$USER")"; then
    log_info "Adding $USER to docker group..."
    run_cmd sudo usermod -aG docker "$USER"
fi

# 4. Initialize XDG user directories (~/Desktop, ~/Pictures, etc.)
if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    log_info "Updating XDG user directories..."
    run_cmd xdg-user-dirs-update
fi

# 5. Set Fish as default login shell
if command -v fish >/dev/null 2>&1; then
    fish_bin="$(command -v fish)"
    current_shell="$(getent passwd "$USER" | cut -d: -f7)"
    if [[ "$current_shell" != "$fish_bin" ]]; then
        log_info "Setting default login shell for $USER to $fish_bin..."
        run_cmd sudo chsh -s "$fish_bin" "$USER"
    else
        log_ok "Default shell is already $fish_bin."
    fi
fi

log_ok "System setup complete."
