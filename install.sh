#!/bin/bash
# install.sh — Install Nick's personal agent setup for every provider.
#
# One global rules file (AGENTS.md) and one skills list (skills.list) are linked,
# never copied, into each provider listed in providers.conf. A link can't drift:
# editing ~/.claude/CLAUDE.md edits AGENTS.md in this repo.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MODE="install"
PROVIDERS_FILE="$SCRIPT_DIR/providers.conf"
SKILLS_FILE="$SCRIPT_DIR/skills.list"
STAMP="$(date +%Y%m%d-%H%M%S)"
PROBLEMS=0

usage() {
  cat <<'EOF'
Usage:
  ./install.sh [all]                         Link the setup into every provider
  ./install.sh <provider>                    Link one provider (see providers.conf)
  ./install.sh doctor                        Check every link; changes nothing
  ./install.sh --dry-run <provider|all>      Show what would change
  ./install.sh profile <name> [target]       Copy a project profile (AGENTS.md)
  ./install.sh list                          List profiles and providers
  ./install.sh workspace [target-dir]        Clone + bootstrap the Benali workspace
                                             (default target: ~/Projects/Benali)

An existing file in a link's place is moved aside to <name>.bak-<time> first.
A real folder in a skill link's place is never touched; doctor reports it.
EOF
}

expand() { local p="$1"; echo "${p/#\~/$HOME}"; }
show() { local p="$1"; echo "${p/#$HOME/~}"; }

# Link dest -> src. Reports OK, LINKED, WOULD, MISSING, DRIFT, or BLOCKED.
link() {
  local src="$1" dest="$2" label
  label="$(show "$dest")"

  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    echo "OK       $label"; return
  fi
  if [[ ! -e "$src" ]]; then
    echo "NOSOURCE $label -> $(show "$src") (source missing)"; PROBLEMS=$((PROBLEMS + 1)); return
  fi

  if [[ "$MODE" == "doctor" ]]; then
    if [[ ! -e "$dest" && ! -L "$dest" ]]; then echo "MISSING  $label"
    elif [[ -d "$dest" && ! -L "$dest" ]]; then echo "BLOCKED  $label is a real folder, not a link"
    else echo "DRIFT    $label is not a link to $(show "$src")"; fi
    PROBLEMS=$((PROBLEMS + 1)); return
  fi
  if [[ "$MODE" == "dry-run" ]]; then
    echo "WOULD    link $label -> $(show "$src")"; return
  fi

  if [[ -d "$dest" && ! -L "$dest" ]]; then
    echo "BLOCKED  $label is a real folder; move it aside by hand"; PROBLEMS=$((PROBLEMS + 1)); return
  fi
  mkdir -p "$(dirname "$dest")"
  if [[ -f "$dest" && ! -L "$dest" ]]; then
    mv "$dest" "$dest.bak-$STAMP"
    echo "SAVED    $label -> $(show "$dest.bak-$STAMP")"
  fi
  ln -sfn "$src" "$dest"
  echo "LINKED   $label -> $(show "$src")"
}

# The repo's own workflow skills are source material for projects, never global.
ensure_absent() {
  local path="$1" label
  label="$(show "$path")"
  [[ -e "$path" || -L "$path" ]] || return 0
  # Report only: a same-named skill may be someone else's, so never delete it here.
  echo "DRIFT    $label shares a name with this repo's project-only skill; remove it by hand if it's ours"
  [[ "$MODE" == "doctor" ]] && PROBLEMS=$((PROBLEMS + 1))
  return 0
}

providers() { grep -Ev '^[[:space:]]*(#|$)' "$PROVIDERS_FILE"; }
skills() { grep -Ev '^[[:space:]]*(#|$)' "$SKILLS_FILE"; }

provider_row() {
  providers | awk -v p="$1" '$1 == p { print; found = 1 } END { exit !found }'
}

# Skills folder entries that nothing here manages: report them so they get a home.
report_unmanaged() {
  local dir="$1" entry name
  [[ -d "$dir" ]] || return 0
  for entry in "$dir"/*; do
    [[ -e "$entry" || -L "$entry" ]] || continue
    name="$(basename "$entry")"
    [[ "$name" == "synced" ]] && continue  # Claude's own synced skills
    skills | awk -v n="$name" '$1 == n { found = 1 } END { exit !found }' && continue
    [[ -d "$SCRIPT_DIR/skills/$name" ]] && continue
    echo "NOTE     $(show "$entry") is not in skills.list"
  done
}

install_provider() {
  local name="$1" row rules skills_dir
  row="$(provider_row "$name")" || { echo "Unknown provider: $name"; list; exit 1; }
  rules="$(expand "$(echo "$row" | awk '{ print $2 }')")"
  skills_dir="$(echo "$row" | awk '{ print $3 }')"

  echo "== $name"
  link "$SCRIPT_DIR/AGENTS.md" "$rules"

  if [[ "$skills_dir" != "-" ]]; then
    skills_dir="$(expand "$skills_dir")"
    while read -r skill src; do
      link "$(expand "$src")" "$skills_dir/$skill"
    done < <(skills)
    for d in "$SCRIPT_DIR"/skills/*/; do ensure_absent "$skills_dir/$(basename "$d")"; done
    [[ "$MODE" == "doctor" ]] && report_unmanaged "$skills_dir"
  fi

  case "$name" in
    claude)
      link "$SCRIPT_DIR/templates/design_system.md" "$HOME/.claude/templates/design_system.md"
      ;;
    codex)
      link "$SCRIPT_DIR/templates/design_system.md" "$HOME/.codex/templates/design_system.md"
      merge_codex_config
      ;;
    opencode)
      # opencode.json is copied once, not linked: OpenCode writes to its own config.
      local cfg="$HOME/.config/opencode/opencode.json"
      if [[ ! -f "$cfg" && "$MODE" == "install" ]]; then
        mkdir -p "$(dirname "$cfg")"; cp "$SCRIPT_DIR/platforms/opencode/opencode.json" "$cfg"; echo "COPIED   $(show "$cfg")"
      fi
      link "$SCRIPT_DIR/templates/design_system.md" "$HOME/.config/opencode/templates/design_system.md"
      for f in "$SCRIPT_DIR"/skills/*/; do ensure_absent "$HOME/.config/opencode/commands/$(basename "$f").md"; done
      ;;
  esac
}

# Codex reads CLAUDE.md where a repo has no AGENTS.md. Remove this once no repo
# keeps a CLAUDE.md (Linear PLAT-196).
merge_codex_config() {
  local config_file="$HOME/.codex/config.toml"
  local desired='project_doc_fallback_filenames = ["CLAUDE.md"]'

  # A top-level TOML key only counts above the first [table] header.
  if [[ -f "$config_file" ]] && awk '/^\[/ { exit } { print }' "$config_file" | grep -Fqx "$desired"; then
    echo "OK       ~/.codex/config.toml CLAUDE.md fallback"; return
  fi
  case "$MODE" in
    doctor) echo "DRIFT    ~/.codex/config.toml CLAUDE.md fallback is missing or inside a [table]"; PROBLEMS=$((PROBLEMS + 1)) ;;
    dry-run) echo "WOULD    put at the top of ~/.codex/config.toml: $desired" ;;
    install)
      mkdir -p "$(dirname "$config_file")"; touch "$config_file"
      cp "$config_file" "$config_file.bak-$STAMP"
      { printf '%s\n' "$desired"; grep -Ev '^project_doc_fallback_filenames[[:space:]]*=' "$config_file"; } > "$config_file.tmp"
      mv "$config_file.tmp" "$config_file"; chmod 600 "$config_file"
      echo "UPDATED  ~/.codex/config.toml CLAUDE.md fallback moved to the top (backup: config.toml.bak-$STAMP)"
      ;;
  esac
}

install_all() {
  local name
  for name in $(providers | awk '{ print $1 }'); do install_provider "$name"; done
}

list() {
  echo "Providers:"; providers | awk '{ print "  - " $1 }'
  echo "Profiles:"
  local d; for d in "$SCRIPT_DIR"/profiles/*/; do echo "  - $(basename "$d")"; done
}

install_profile() {
  local profile_name="$1" target_dir="${2:-.}"
  local profile_dir="$SCRIPT_DIR/profiles/$profile_name"

  if [[ -z "$profile_name" || ! -d "$profile_dir" ]]; then
    echo "Error: profile '$profile_name' not found."; list; exit 1
  fi
  if [[ ! -d "$target_dir" ]]; then
    echo "Error: target directory '$target_dir' does not exist."; exit 1
  fi
  target_dir="$(cd "$target_dir" && pwd)"

  # Profiles are copied, not linked: a project owns and edits its own AGENTS.md.
  local f dest
  for f in "$profile_dir"/*; do
    [[ -f "$f" ]] || continue
    dest="$target_dir/$(basename "$f")"
    if [[ -e "$dest" ]]; then echo "SKIP     $dest exists"; continue; fi
    if [[ "$MODE" == "dry-run" ]]; then echo "WOULD    copy $dest"; continue; fi
    cp "$f" "$dest"; echo "COPIED   $dest"
  done
}

WORKSPACE_REPO="theNickNance/benali-workspace"
WORKSPACE_URL="https://github.com/theNickNance/benali-workspace.git"

is_workspace_repo() {
  local dir="$1"

  if [[ -f "$dir/workspace-manifest.yaml" ]]; then
    return 0
  fi
  # Require $dir to be the repo root, not a subdirectory of it — `git -C` walks
  # up to the enclosing repo, which would misdetect subdirs as the workspace.
  local toplevel
  toplevel="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || return 1
  if [[ "$(cd "$toplevel" && pwd -P)" != "$(cd "$dir" && pwd -P)" ]]; then
    return 1
  fi
  if git -C "$dir" remote get-url origin 2>/dev/null | grep -q "benali-workspace"; then
    return 0
  fi
  return 1
}

install_workspace() {
  local target_dir="${1:-$HOME/Projects/Benali}"

  if [[ "$MODE" == "doctor" ]]; then
    if [[ -d "$target_dir" ]] && is_workspace_repo "$target_dir"; then
      echo "OK       workspace at $target_dir"
    else
      echo "MISSING  workspace at $target_dir"
    fi
    return
  fi

  if [[ "$MODE" == "dry-run" ]]; then
    if [[ -d "$target_dir" ]] && is_workspace_repo "$target_dir"; then
      echo "WOULD    skip clone ($target_dir is already the benali-workspace repo)"
    elif [[ -e "$target_dir" ]]; then
      echo "Error: $target_dir exists but is not the benali-workspace repo."
      echo "Move it aside or pass a different target directory."
      exit 1
    else
      echo "WOULD    clone $WORKSPACE_REPO -> $target_dir"
    fi
    echo "WOULD    run $target_dir/bootstrap.sh"
    return
  fi

  if [[ -e "$target_dir" ]]; then
    if is_workspace_repo "$target_dir"; then
      echo "SKIP     clone ($target_dir is already the benali-workspace repo)"
    else
      echo "Error: $target_dir exists but is not the benali-workspace repo."
      echo "Move it aside or pass a different target directory."
      exit 1
    fi
  else
    local clone_ok=0
    if command -v gh >/dev/null 2>&1; then
      echo "CLONE    $WORKSPACE_REPO -> $target_dir"
      if ! gh repo clone "$WORKSPACE_REPO" "$target_dir"; then
        clone_ok=1
      fi
    else
      echo "CLONE    $WORKSPACE_URL -> $target_dir (gh not found, using git)"
      if ! git clone "$WORKSPACE_URL" "$target_dir"; then
        clone_ok=1
      fi
    fi
    if [[ "$clone_ok" -ne 0 ]]; then
      echo "Error: clone of $WORKSPACE_REPO failed."
      echo "The repo is private — run 'gh auth login' first (or set up git credentials)."
      exit 1
    fi
  fi

  echo "BOOT     $target_dir/bootstrap.sh"
  "$target_dir/bootstrap.sh"
}

if [[ "${1:-}" == "--dry-run" ]]; then MODE="dry-run"; shift; fi

COMMAND="${1:-all}"

case "$COMMAND" in
  all) install_all ;;
  doctor)
    MODE="doctor"; install_all
    echo
    if [[ "$PROBLEMS" -eq 0 ]]; then echo "doctor: all good"; else echo "doctor: $PROBLEMS problem(s). Run ./install.sh to fix links."; exit 1; fi
    ;;
  profile) install_profile "${2:-}" "${3:-.}" ;;
  workspace) install_workspace "${2:-}" ;;
  list) list ;;
  -h|--help|help) usage ;;
  *)
    if provider_row "$COMMAND" >/dev/null; then install_provider "$COMMAND"; else echo "Unknown command: $COMMAND"; echo; usage; exit 1; fi
    ;;
esac

[[ "$MODE" == "install" && "$PROBLEMS" -gt 0 ]] && { echo; echo "$PROBLEMS problem(s) need a hand fix (see BLOCKED / NOSOURCE above)."; exit 1; }
exit 0
