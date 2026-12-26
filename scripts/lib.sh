#!/usr/bin/env bash
# Shared logging, flag helpers, and package-list parser for kaDEX

# Colors (disabled if stdout is not a terminal)
if [[ -t 1 ]]; then
    C_RESET='\033[0m'
    C_BOLD='\033[1m'
    C_BLUE='\033[38;5;75m'
    C_CYAN='\033[38;5;81m'
    C_GREEN='\033[38;5;114m'
    C_YELLOW='\033[38;5;221m'
    C_RED='\033[38;5;203m'
else
    C_RESET='' C_BOLD='' C_BLUE='' C_CYAN='' C_GREEN='' C_YELLOW='' C_RED=''
fi

log_step() { printf '\n%b%b==>%b %b%s%b\n' "$C_BOLD" "$C_BLUE" "$C_RESET" "$C_BOLD" "$*" "$C_RESET"; }
log_info() { printf '    %b[info]%b %s\n' "$C_CYAN" "$C_RESET" "$*"; }
log_ok()   { printf '    %b[ ok ]%b %s\n' "$C_GREEN" "$C_RESET" "$*"; }
log_warn() { printf '    %b[warn]%b %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
log_err()  { printf '    %b[err ]%b %s\n' "$C_RED" "$C_RESET" "$*" >&2; }

run_cmd() {
    if [[ "${DRY_RUN:-0}" -eq 1 ]]; then
        printf '    %b[dry-run]%b %s\n' "$C_YELLOW" "$C_RESET" "$*"
        return 0
    fi
    "$@"
}

# Read package names from a .lst file (strips comments and blank lines)
read_pkg_list() {
    local file="$1"
    awk '{ sub(/#.*/, ""); gsub(/^[ \t]+|[ \t]+$/, ""); if ($0 != "") print $0 }' "$file"
}
