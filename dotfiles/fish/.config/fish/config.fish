# Fish Interactive Entry Point (Fish Best Practices)
# Non-interactive env/PATH live in conf.d/00-xdg.fish & conf.d/10-paths.fish.
# Abbreviations & aliases live in conf.d/20-aliases.fish.
# Custom functions are lazy-loaded from functions/*.fish.

status is-interactive; or return

set -g fish_greeting

# Theme (catppuccin/fish plugin)
if functions -q fish_config
    fish_config theme choose catppuccin-frappe --color-theme=dark 2>/dev/null
end

# fzf shell integration + custom fzf helpers
if type -q fzf
    fzf --fish | source
    for f in "$XDG_CONFIG_HOME/fish/functions/fzf/"*.fish
        test -r "$f"; and source "$f"
    end
end

# Alt+1..9 history recall
if functions -q bind_M_n_history
    bind_M_n_history
end
