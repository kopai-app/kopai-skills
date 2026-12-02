#!/usr/bin/env bash
# Builds the ZIP to upload at https://platform.openai.com/plugins from
# plugins/kopai, holding only what OpenAI should see: the Codex manifest, the
# MCP declaration, the portable skills, the icon and the license, at the
# archive root.
#
# WHY an allowlist: the Codex manifest loads only ./skills/, but OpenAI's
# docs don't say the portal ignores the rest of the folder, nor which
# manifest it reads when .claude-plugin/plugin.json is there too. Leaving out
# claude-skills/, oncall-skills/, .claude-plugin/ and the Claude-facing
# README and NOTICE keeps both questions from arising. A file added to the
# plugin later stays out until it is added here.
#
# WHY only files git tracks: the upload is public, so a scratch file, an
# editor backup or a node_modules/ left in a skill folder must not reach it.
# Ignored files are skipped. An untracked file that isn't ignored stops the
# build, because it is either a new file that needs `git add` or leftover
# work to delete. Uncommitted changes to tracked files go in, with a warning.
#
# Usage: scripts/openai-zip.sh <out.zip>   (an existing file is replaced)

set -euo pipefail

if [ $# -ne 1 ]; then
  echo "usage: scripts/openai-zip.sh <out.zip>" >&2
  exit 2
fi

root="$(cd -- "$(dirname -- "$0")/.." >/dev/null && pwd)"
plugin="$root/plugins/kopai"
include=(.codex-plugin .mcp.json skills assets LICENSE)

# Resolved in its own statement: inside `out="$(…)/$(…)"` a failed cd is
# hidden by the later substitution, and the ZIP would land in /.
if ! outdir="$(cd -- "$(dirname -- "$1")" >/dev/null 2>&1 && pwd)"; then
  echo "✘ $(dirname -- "$1") is not a folder" >&2
  exit 1
fi
out="$outdir/$(basename -- "$1")"

for path in "${include[@]}"; do
  if [ ! -e "$plugin/$path" ]; then
    echo "✘ plugins/kopai/$path is missing" >&2
    exit 1
  fi
done

untracked="$(git -C "$plugin" ls-files --others --exclude-standard -- "${include[@]}")"
if [ -n "$untracked" ]; then
  echo "✘ untracked files under the packaged paths; git add or delete them:" >&2
  printf '%s\n' "$untracked" | sed 's|^|  plugins/kopai/|' >&2
  exit 1
fi
if ! git -C "$plugin" diff --quiet HEAD -- "${include[@]}"; then
  echo "! packaging uncommitted changes:" >&2
  git -C "$plugin" diff --name-only --relative HEAD -- "${include[@]}" |
    sed 's|^|  plugins/kopai/|' >&2
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

count=0
while IFS= read -r -d '' file; do
  mkdir -p "$work/$(dirname -- "$file")"
  cp -p "$plugin/$file" "$work/$file"
  count=$((count + 1))
done < <(git -C "$plugin" ls-files -z -- "${include[@]}")

rm -f "$out"
(cd "$work" && zip -qrX "$out" .)
version="$(node -p 'require(process.argv[1]).version' "$work/.codex-plugin/plugin.json")"
echo "✔ wrote $out: kopai $version, $count files"
