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
# Usage: scripts/openai-zip.sh <out.zip>   (an existing file is replaced)

set -euo pipefail

if [ $# -ne 1 ]; then
  echo "usage: scripts/openai-zip.sh <out.zip>" >&2
  exit 2
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
plugin="$root/plugins/kopai"
out="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
include=(.codex-plugin .mcp.json skills assets LICENSE)

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

for path in "${include[@]}"; do
  if [ ! -e "$plugin/$path" ]; then
    echo "✘ plugins/kopai/$path is missing" >&2
    exit 1
  fi
  cp -R "$plugin/$path" "$work/"
done
find "$work" -name .DS_Store -delete

rm -f "$out"
(cd "$work" && zip -qrX "$out" .)
version="$(node -p 'require(process.argv[1]).version' "$work/.codex-plugin/plugin.json")"
echo "✔ wrote $out: kopai $version, $(find "$work" -type f | wc -l | tr -d ' ') files"
