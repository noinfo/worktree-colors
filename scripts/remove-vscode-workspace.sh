#!/bin/sh
# Deletes the Worktree Colors workspace file that belongs to a worktree.
# Usage: remove-vscode-workspace.sh <worktree path>
# Meant as a worktrunk post-remove hook; see README.
set -eu

p="${1%/}"
[ -n "$p" ] || { echo "usage: $0 <worktree path>" >&2; exit 2; }

case "$(uname -s)" in
  Darwin) base="$HOME/Library/Application Support/Code" ;;
  Linux) base="${XDG_CONFIG_HOME:-$HOME/.config}/Code" ;;
  *) base="${APPDATA:-$HOME/AppData/Roaming}/Code" ;;
esac
# Override for VS Code Insiders / VSCodium / custom user-data-dir.
dir="${WORKTREE_COLORS_DIR:-$base/User/globalStorage/local.worktree-colors/workspaces}"

# Same naming as the extension: <basename, non [A-Za-z0-9_.-] runs -> _>-<sha1(path)[0:8]>
name=$(basename "$p" | sed -E 's/[^A-Za-z0-9_.-]+/_/g')
if command -v shasum >/dev/null 2>&1; then
  id=$(printf %s "$p" | shasum | cut -c1-8)
else
  id=$(printf %s "$p" | sha1sum | cut -c1-8)
fi

rm -f "$dir/$name-$id.code-workspace"
