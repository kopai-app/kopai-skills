#!/usr/bin/env bash
# Runs the eval cases in evals/kopai/ against the kopai and kopai-oncall
# plugins together, as a Claude Tag bundle installs them.
#
# WHY a bundle: the routing cases need root-cause-analysis (kopai) and
# kopai-triage (kopai-oncall) loaded at once, and `claude plugin eval`
# loads one plugin. So this script copies plugins/kopai into a temporary
# folder and adds kopai-oncall's skills to it as oncall-skills/, listed in
# the copy's manifest: the shape the two plugins had before they were
# split.
#
# WHY the cases are copied in: `claude plugin eval --eval-dir` only accepts
# a directory inside the plugin, and the cases must not ship to users. So
# they live at the repo root, and this script copies them into the bundle
# (a new folder per run, so runs can overlap), moves the results back to
# evals/kopai/results/ and removes the bundle. The bundle is a new folder
# each time, so pass --trust-plugin to skip the trust prompt.
#
# Paths you pass (--json, --report, --output-dir) are relative to where you
# run the script. Mock recordings that a run tells you to adopt go into
# evals/kopai/mocks/.replay/, not into the eval-run path it prints.
#
# Usage: scripts/eval.sh [claude plugin eval options]
#   e.g. scripts/eval.sh --trust-plugin --runs 1 --ablation none --judge-model sonnet
# CLAUDE_CODE_VERSION overrides the pinned Claude Code version.

set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cases="$root/evals/kopai"
version="${CLAUDE_CODE_VERSION:-2.1.322}"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/kopai-eval.XXXXXX")"
bundle="$tmp/kopai"
eval_dir="eval-run"

cleanup() {
  if [ -d "$bundle/$eval_dir/results" ]; then
    mkdir -p "$cases/results"
    cp -R "$bundle/$eval_dir/results/." "$cases/results/"
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

cp -R "$root/plugins/kopai" "$bundle"
# Leftovers in the working tree (an old oncall-skills/ with a .DS_Store, an
# eval-run copy) would make the copies below nest instead of replace.
rm -rf "$bundle/oncall-skills" "$bundle/$eval_dir" "$bundle"/eval-run-*
cp -R "$root/plugins/kopai-oncall/skills" "$bundle/oncall-skills"
node -e '
  const fs = require("fs");
  const path = process.argv[1];
  const manifest = JSON.parse(fs.readFileSync(path, "utf8"));
  manifest.skills.push("./oncall-skills/");
  fs.writeFileSync(path, JSON.stringify(manifest, null, 2) + "\n");
' "$bundle/.claude-plugin/plugin.json"
cp -R "$cases" "$bundle/$eval_dir"
rm -rf "$bundle/$eval_dir/results"

npx --yes "@anthropic-ai/claude-code@$version" plugin eval "$bundle" --eval-dir "$eval_dir" "$@"
