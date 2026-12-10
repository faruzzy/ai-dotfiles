#!/usr/bin/env bash
# Links this repo's agent config into ~/.claude, ~/.codex, and ~/.gemini.
# Idempotent: safe to re-run. Existing real files are moved to
# ~/.ai-dotfiles-backup/<timestamp>/ before being replaced.
#
#   ./install.sh            apply
#   ./install.sh --dry-run  print what would change, touch nothing

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_HOME="$HOME/.claude"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
AGY_HOME="$HOME/.gemini/config"
AGY_CLI_HOME="$HOME/.gemini/antigravity-cli"
BACKUP_DIR="$HOME/.ai-dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=1

BLUE='\033[0;34m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
log_info()    { printf '%b\n' "${BLUE}[INFO]${NC} $1"; }
log_success() { printf '%b\n' "${GREEN}[OK]${NC} $1"; }
log_warning() { printf '%b\n' "${YELLOW}[WARN]${NC} $1"; }

run() {
    if (( DRY_RUN )); then printf '  would run: %s\n' "$*"; else "$@"; fi
}

backup() {
    local target="$1"
    local dest="$BACKUP_DIR${target#"$HOME"}"
    run mkdir -p "$(dirname "$dest")"
    run mv "$target" "$dest"
    log_warning "backed up $target -> $dest"
}

# link <source in repo> <target in $HOME>
link() {
    local src="$1" target="$2"
    if [[ -L "$target" && "$(readlink "$target")" == "$src" ]]; then
        return 0
    fi
    run mkdir -p "$(dirname "$target")"
    if [[ -L "$target" ]]; then
        run rm "$target"
    elif [[ -e "$target" ]]; then
        backup "$target"
    fi
    run ln -s "$src" "$target"
    log_success "linked ${target/#"$HOME"/\~}"
}

# Remove symlinks in <dir> that point into this repo but whose source is gone
# (a skill that was deleted or renamed here).
prune_dangling() {
    local dir="$1" entry
    [[ -d "$dir" ]] || return 0
    for entry in "$dir"/*; do
        if [[ -L "$entry" && "$(readlink "$entry")" == "$REPO"/* && ! -e "$entry" ]]; then
            run rm "$entry"
            log_info "removed stale link ${entry/#"$HOME"/\~}"
        fi
    done
}

link_instructions() {
    log_info "Global instructions"
    link "$REPO/global/AGENTS.md" "$CLAUDE_HOME/CLAUDE.md"
    link "$REPO/global/AGENTS.md" "$CODEX_HOME/AGENTS.md"
    link "$REPO/global/AGENTS.md" "$AGY_HOME/AGENTS.md"
}

link_skills() {
    log_info "Skills"
    local skill name
    for skill in "$REPO"/skills/*/; do
        skill="${skill%/}"
        name="$(basename "$skill")"
        link "$skill" "$CLAUDE_HOME/skills/$name"
        link "$skill" "$CODEX_HOME/skills/$name"
        link "$skill" "$AGY_HOME/skills/$name"
    done
    prune_dangling "$CLAUDE_HOME/skills"
    prune_dangling "$CODEX_HOME/skills"
    prune_dangling "$AGY_HOME/skills"
}

link_claude_settings() {
    log_info "Claude settings"
    link "$REPO/claude/settings.json" "$CLAUDE_HOME/settings.json"
}

link_codex_rules() {
    log_info "Codex rules"
    link "$REPO/codex/ai-dotfiles.rules" "$CODEX_HOME/rules/ai-dotfiles.rules"
}

# Write each top-level `key = value` from codex/config.base.toml into
# config.toml: replace the key where it is defined at top level, else insert
# it before the first [table].
merge_codex_config() {
    log_info "Codex config baseline"
    local config="$CODEX_HOME/config.toml"
    local base="$REPO/codex/config.base.toml"
    local tmp key line
    [[ -f "$config" ]] || { run mkdir -p "$CODEX_HOME"; run touch "$config"; }

    tmp="$(mktemp)"
    cp "$config" "$tmp" 2>/dev/null || : > "$tmp"

    while IFS= read -r line; do
        [[ "$line" =~ ^([A-Za-z0-9_]+)[[:space:]]*= ]] || continue
        key="${BASH_REMATCH[1]}"
        awk -v key="$key" -v line="$line" '
            BEGIN { done = 0; in_table = 0 }
            /^[[:space:]]*\[/ {
                if (!done) { print line; print ""; done = 1 }
                in_table = 1
            }
            !in_table && $0 ~ "^[[:space:]]*" key "[[:space:]]*=" {
                if (!done) { print line; done = 1 }
                next
            }
            { print }
            END { if (!done) print line }
        ' "$tmp" > "$tmp.next"
        mv "$tmp.next" "$tmp"
    done < "$base"

    if cmp -s "$tmp" "$config"; then
        rm "$tmp"
        return 0
    fi
    if (( DRY_RUN )); then
        diff -u "$config" "$tmp" || true
        rm "$tmp"
        return 0
    fi
    mkdir -p "$BACKUP_DIR"
    cp "$config" "$BACKUP_DIR/codex-config.toml"
    mv "$tmp" "$config"
    log_success "updated ${config/#"$HOME"/\~} (previous copy in $BACKUP_DIR)"
}

# Merge baseline keys and permission lists from agy/settings.base.json into
# ~/.gemini/antigravity-cli/settings.json without touching machine-local fields
# (such as trustedWorkspaces or user-added permissions).
merge_agy_settings() {
    log_info "Antigravity CLI settings baseline"
    if ! command -v python3 >/dev/null; then
        log_warning "python3 not found, skipping Antigravity CLI settings merge"
        return 0
    fi
    local config="$AGY_CLI_HOME/settings.json"
    local base="$REPO/agy/settings.base.json"
    local tmp status=0

    tmp="$(mktemp)"
    python3 -I - "$config" "$base" "$tmp" <<'PY' || status=$?
import json, os, sys

config_path, base_path, out_path = sys.argv[1:4]
try:
    with open(base_path, "r", encoding="utf-8") as f:
        base = json.load(f)
    if not isinstance(base, dict):
        sys.exit(20)
except (OSError, ValueError):
    sys.exit(20)

existed = os.path.exists(config_path) and os.path.getsize(config_path) > 0
if existed:
    try:
        with open(config_path, "r", encoding="utf-8") as f:
            data = json.load(f)
        if not isinstance(data, dict):
            sys.exit(21)
    except (OSError, ValueError):
        sys.exit(21)
else:
    data = {}

changed = not existed
for key, val in base.items():
    if key == "permissions" and isinstance(val, dict):
        perms = data.get("permissions")
        if not isinstance(perms, dict):
            perms = {}
            data["permissions"] = perms
            changed = True
        for list_name, entries in val.items():
            if not isinstance(entries, list):
                if perms.get(list_name) != entries:
                    perms[list_name] = entries
                    changed = True
                continue
            current = perms.get(list_name)
            if not isinstance(current, list):
                current = []
                perms[list_name] = current
                changed = True
            for entry in entries:
                if entry not in current:
                    current.append(entry)
                    changed = True
    elif data.get(key) != val:
        data[key] = val
        changed = True

if not changed:
    sys.exit(10)

with open(out_path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PY

    if (( status == 10 )); then
        rm -f "$tmp"
        return 0
    elif (( status == 20 )); then
        rm -f "$tmp"
        log_warning "invalid JSON object in agy/settings.base.json"
        return 1
    elif (( status == 21 )); then
        rm -f "$tmp"
        log_warning "could not read ${config/#"$HOME"/\~} as a JSON object; skipping."
        return 0
    elif (( status != 0 )); then
        rm -f "$tmp"
        log_warning "failed to merge agy/settings.base.json into ${config/#"$HOME"/\~}"
        return 1
    fi

    if (( DRY_RUN )); then
        if [[ -f "$config" ]]; then
            diff -u "$config" "$tmp" || true
        else
            diff -u /dev/null "$tmp" || true
        fi
        rm -f "$tmp"
        return 0
    fi

    mkdir -p "$AGY_CLI_HOME"
    if [[ -f "$config" ]]; then
        mkdir -p "$BACKUP_DIR"
        cp "$config" "$BACKUP_DIR/agy-settings.json"
        mv "$tmp" "$config"
        log_success "updated ${config/#"$HOME"/\~} (previous copy in $BACKUP_DIR)"
    else
        mv "$tmp" "$config"
        log_success "created ${config/#"$HOME"/\~}"
    fi
}

# Exit 0 if the server is registered, 1 if not, 2 if the config can't be read.
# `agy mcp add` overwrites an existing server, so unreadable must not mean missing.
agy_mcp_registered() {
    local config="$AGY_HOME/mcp_config.json"
    [[ -e "$config" || -L "$config" ]] || return 1
    command -v python3 >/dev/null || return 2
    python3 -I - "$config" "$1" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict):
        sys.exit(2)
    servers = data.get("mcpServers")
    if servers is None:
        servers = {}
    elif not isinstance(servers, dict):
        sys.exit(2)
except (OSError, ValueError):
    sys.exit(2)
sys.exit(0 if sys.argv[2] in servers else 1)
PY
}

# Register each server in mcp/servers.txt with all CLIs. Servers that already
# exist are left untouched, so edit or remove them with `claude mcp` /
# `codex mcp` / `agy mcp` directly.
add_mcp_servers() {
    log_info "MCP servers"
    local name cmd agy_status
    while read -r name cmd <&3; do
        [[ -z "$name" || "$name" == \#* ]] && continue
        # $cmd is word-split on purpose: it's a command plus its args.
        # shellcheck disable=SC2086
        if ! command -v claude >/dev/null; then
            log_warning "claude CLI not found, skipping $name"
        elif claude mcp get "$name" >/dev/null 2>&1; then
            :
        else
            run claude mcp add --scope user "$name" -- $cmd
        fi
        # shellcheck disable=SC2086
        if ! command -v codex >/dev/null; then
            log_warning "codex CLI not found, skipping $name"
        elif codex mcp get "$name" >/dev/null 2>&1; then
            :
        else
            run codex mcp add "$name" -- $cmd
        fi
        if ! command -v agy >/dev/null; then
            log_warning "agy CLI not found, skipping $name"
        else
            agy_status=0
            agy_mcp_registered "$name" || agy_status=$?
            if (( agy_status == 0 )); then
                :
            elif (( agy_status == 1 )); then
                # shellcheck disable=SC2086
                run agy mcp add "$name" -- $cmd
            else
                log_warning "could not read ~/.gemini/config/mcp_config.json, skipping $name"
            fi
        fi
    done 3< "$REPO/mcp/servers.txt"
}

main() {
    (( DRY_RUN )) && log_info "Dry run: nothing will be changed"
    link_instructions
    link_skills
    link_claude_settings
    link_codex_rules
    merge_codex_config
    merge_agy_settings
    add_mcp_servers
    log_success "Done. Start a new Claude Code / Codex / Antigravity session to pick up changes."
}

main
