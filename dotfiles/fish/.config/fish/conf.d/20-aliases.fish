# Interactive Abbreviations & Aliases (Fish Best Practices)
status is-interactive; or return

# Package Management
abbr -a paci 'sudo pacman -S'
abbr -a pacr 'sudo pacman -Rncs'
abbr -a pacu 'sudo pacman -Syu'

# Navigation & Directories
abbr -a ppp 'cd ~/Projects/'
abbr -a mkdir 'mkdir -p'
alias ..='cd ..'
alias ...='cd ../..'
alias .3='cd ../../..'
alias .4='cd ../../../..'
alias .5='cd ../../../../..'

# File Listing (eza) & Viewing (bat)
if type -q eza
    alias l='eza -lh --icons=auto'
    alias ls='eza -1 --icons=auto'
    alias ll='eza -lha --icons=auto --sort=name --group-directories-first'
    alias ld='eza -lhD --icons=auto'
    alias lt='eza --icons=auto --tree'
end

if type -q bat
    alias cat='bat'
end

# Tools & Config Shortcuts
alias c='clear'
alias y='yazi'
alias nv='nvim'
alias g='git'
alias srcfsh='source "$XDG_CONFIG_HOME/fish/config.fish"'

abbr -a lzg lazygit
abbr -a lzd lazydocker
abbr -a grab ghgrab
abbr -a pyver 'python3 -m http.server'
abbr -a fishconf 'nvim "$XDG_CONFIG_HOME/fish/"'
abbr -a wezconf 'nvim "$XDG_CONFIG_HOME/wezterm/wezterm.lua"'
abbr -a hypconf 'nvim "$XDG_CONFIG_HOME/hypr/hyprland.lua"'

# Homelab SSH
alias sh:mac='ssh kash@192.168.1.25'
alias sh:pve='ssh root@192.168.1.10'
alias sh:pcc='ssh root@192.168.1.20'

# Rewritten without nushell dependency (pure awk + column)
function pve-ips --description 'List Proxmox VM/CT IPs sorted by net1_ip'
    ssh root@10.1.0.1 "/root/Custom-Scripts/better-ip-list.sh" \
        | awk -F, 'NR==1 { print $1","$2","$3","$4","$5; next } { print $1","$2","$3","$4","$5 | "sort -t, -k5" }' \
        | column -t -s,
end
