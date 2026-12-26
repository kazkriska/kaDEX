# kaDEX

A clean, ground-up **Arch Linux + Hyprland (Native Lua)** desktop scaffold built to replace HyDE without the hidden Python/Lua virtual environments, 70+ wrapper scripts, Wallbash overhead, or KDE/Qt5 leftovers.

## Stack Highlights
- **Compositor:** Hyprland (Native Lua `hyprland.lua`) + **UWSM**
- **Display Manager:** `greetd` + `tuigreet`
- **Theme:** Static **Agency** palette (dark navy `#080f1d`, electric blue `#3b82f6`, gold `#c9a227`), GTK3/GTK4 + Qt6/Kvantum only
- **Visual Modes:** Boots in **Powersaver** (0 gaps, 0 rounding, no blur/animations, 1px border) with live toggle to **Hypr Mode** via `SUPER + SHIFT + M` or the Waybar `PS`/`HYPR` pill
- **Desktop Suite:** Waybar (standalone Layout 11 with nested Date/Time pill), Rofi (apps, windows, clipboard, calc, power menu, live `hyprctl binds -j` keybind cheat sheet), Dunst, `awww`, Hyprlock (greetd-style), Hypridle (standard laptop timeouts), Hyprsunset, `grim` + `slurp` + `satty` + `hyprpicker`, `wpctl` + `brightnessctl` OSD
- **Shell & Terminals:** Fish (best-practice layout + Fisher + Catppuccin Frappe + `fzf`), WezTerm (primary) + Kitty (fallback), Yazi + Thunar, Neovim
- **Dotfiles Manager:** GNU Stow (`dotfiles/`)

## Fresh Minimal Arch Linux Install

After installing minimal Arch Linux (with `git` and a working network):

```bash
git clone https://github.com/kazkriska/kaDEX.git ~/Projects/kaDEX
cd ~/Projects/kaDEX
./install.sh
sudo reboot
```

### Installer Flags
| Flag | Behavior |
| :--- | :--- |
| `./install.sh` | Full install: pacman prep → `paru` → `core.lst` + `aur-core.lst` + `apps.lst` → `greetd`/services/Fish → Stow dotfiles + interactive Neovim prompt |
| `./install.sh --core-only` | Core Hyprland desktop only (skips optional personal apps in `packages/apps.lst`) |
| `./install.sh --dotfiles-only` | Only restow dotfiles & Agency theme assets (fast config refresh) |
| `./install.sh --nvim=none\|basic\|full` | Pre-select Neovim profile (skips interactive prompt): `none` (default), `basic` (LazyVim + retrobox + QoL), or `full` (full custom spec) |
| `./install.sh --dry-run` | Preview every step without making any changes |

## Repository Structure
```text
kaDEX/
├── install.sh              # Main orchestrator CLI
├── packages/
│   ├── core.lst            # Core official Arch packages (Hyprland, Waybar, PipeWire, fonts, etc.)
│   ├── aur-core.lst        # Core AUR packages (awww, Bibata cursor, Tela-circle-blue icons)
│   └── apps.lst            # Personal/optional apps (skippable via --core-only)
├── scripts/
│   ├── lib.sh              # Shared logging, dry-run wrapper, list parser
│   ├── 00-preflight.sh     # Arch check, pacman.conf spice, multilib, base-devel
│   ├── 10-paru.sh          # Builds & installs paru-bin if absent
│   ├── 20-packages.sh      # Installs core, aur-core, and optional apps
│   ├── 30-system.sh        # Configures greetd/tuigreet, systemd services, Fish shell
│   └── 40-stow.sh          # Installs Agency GTK theme, backs up conflicts, stows dotfiles, bootstraps Fisher
├── system/etc/greetd/      # greetd + tuigreet config
├── assets/themes/Agency/   # Bundled Agency GTK2/3/4 theme
└── dotfiles/               # 11 GNU Stow packages (hypr, scripts, waybar, rofi, dunst, fish, wezterm, kitty, uwsm, xdg, theming) + optional nvim-basic / nvim-full
```

## Roadmap / TODO (v1.1)
- [ ] **Emoji Picker (`SUPER + ,`)** — Lightweight standalone Rofi emoji picker script (`hypr-emoji`) with `wl-copy` / auto-paste support.
- [ ] **Glyph / Nerd Font Picker (`SUPER + .`)** — Lightweight standalone Rofi glyph picker script (`hypr-glyph`) for Nerd Font icons & Unicode symbols.
- [ ] **Clipboard Manager Actions (`SUPER + SHIFT + V`)** — Delete individual `cliphist` entries or wipe clipboard history via Rofi.
