# User PATH Additions (deduplicated & idempotent via fish_add_path)

set -gx BUN_INSTALL "$HOME/.bun"

for dir in \
    "$HOME/.local/bin" \
    "$BUN_INSTALL/bin" \
    "$HOME/.pi/agent/bin" \
    "$HOME/.lmstudio/bin"
    if test -d "$dir"
        fish_add_path --path "$dir"
    end
end
