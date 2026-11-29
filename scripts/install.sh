#!/usr/bin/env bash
# Links this repository's skills into the user's Codex skills directory (Linux and macOS).
# Same behaviour as install.ps1, which stays as the Windows version: symbolic links instead
# of junctions, without downloads or configuration changes. All names are checked before
# any link is created, and an existing skill is never replaced.
# --uninstall removes only links to the exact matching skill in this repository.
#
# Usage:
#   scripts/install.sh [--uninstall] [--dry-run] [--dest DIR]
set -euo pipefail

uninstall=false
dry_run=false
destination="$HOME/.agents/skills"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --uninstall) uninstall=true; shift ;;
    --dry-run) dry_run=true; shift ;;
    --dest) destination="${2:?Missing value for --dest.}"; shift 2 ;;
    -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

repo_skills="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/skills"
run() { if $dry_run; then echo "would: $*"; else "$@"; fi; }

skills=()
for skill in "$repo_skills"/*/; do
  skill="${skill%/}"
  [[ -f "$skill/SKILL.md" ]] && skills+=("$skill")
done

is_expected_link() { [[ -L "$1" && "$(readlink "$1")" == "$2" ]]; }

# Preflight all names before creating any links. Never replace an existing skill.
if ! $uninstall; then
  for skill in "${skills[@]}"; do
    link="$destination/$(basename "$skill")"
    if [[ -e "$link" || -L "$link" ]] && ! is_expected_link "$link" "$skill"; then
      echo "Destination already exists and is not this repository's link: $link" >&2
      exit 1
    fi
  done
  [[ -d "$destination" ]] || run mkdir -p -- "$destination"
fi

for skill in "${skills[@]}"; do
  name="$(basename "$skill")"
  link="$destination/$name"
  if $uninstall; then
    if is_expected_link "$link" "$skill"; then
      run rm -- "$link"   # removes the link itself, never its target contents
      echo "Removed $name"
    fi
  elif is_expected_link "$link" "$skill"; then
    echo "Already installed: $name"
  elif [[ -e "$link" || -L "$link" ]]; then
    echo "Destination changed during installation: $link" >&2
    exit 1
  else
    run ln -s -- "$skill" "$link"
    echo "Installed $name -> $link"
  fi
done
