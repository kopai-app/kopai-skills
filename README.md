# kopai-skills

Kopai's agent skills and its Claude plugin. This is the only place a Kopai
skill is edited.

## Install

- **Claude** (Claude Code, claude.ai, Claude Tag): the `kopai` plugin from
  the Claude Directory (not listed yet), with all of the skills below.
- **Grok Build:** the `kopai` plugin from xAI's plugin marketplace (not
  listed yet), with the Kopai MCP server and the portable skills.
- **ChatGPT and Codex:** the `kopai` plugin from OpenAI's plugin directory
  (not listed yet), with the Kopai MCP server and the portable skills.
  ChatGPT offers only `root-cause-analysis`, because the other two run
  Node.js.
- **Any other agent** (Cursor, Copilot, Gemini CLI…): the portable
  skills, with the [skills CLI](https://github.com/vercel-labs/skills):

  ```bash
  npx skills add kopai-app/kopai-skills/plugins/kopai/skills
  ```

  This installs `root-cause-analysis`, `create-dashboard` and
  `otel-instrumentation`, and `npx skills update` keeps them current. Leave
  out the path and the CLI also offers the Claude-only skills.

- **Tessl:** `tessl install kopai/<skill>` (see [Tessl](#tessl)).

## Layout

```
plugins/kopai/                 the plugin: everything in here ships to users
├── .claude-plugin/            Claude manifest (loads all three skill folders) and icon
├── .grok-plugin/              Grok Build manifest (loads only skills/)
├── .codex-plugin/             OpenAI manifest for ChatGPT and Codex (loads only skills/)
├── .mcp.json                  Kopai's MCP server, https://api.kopai.app/v2/mcp
├── assets/                    the icon for OpenAI's listing
├── skills/                    portable skills: root-cause-analysis, create-dashboard, otel-instrumentation
├── claude-skills/             Claude-only: create-live-page (needs Claude's page runtime)
├── oncall-skills/             Claude Tag on-call workflow, the seven kopai-* skills
└── README.md, LICENSE, NOTICE
evals/kopai/                   claude plugin eval cases and mocks; ships to nobody
scripts/                       eval.sh, check-manifests.mjs, tessl-stage.mjs,
                               tessl-check-packages.sh, openai-zip.sh
tessl/skills.json              which skills Tessl publishes
test-fixtures/                 a fictional incident to dry-run on-call against a local Kopai
```

One plugin, with skills in folders that each platform's manifest selects:
Claude's loads all three; Grok Build's and OpenAI's load only `skills/`.
Each portable skill also has an `agents/openai.yaml` that only OpenAI
reads: the skill's listing text, and whether ChatGPT, Codex or both offer
it. The skill text is the same for every platform.

- **`skills/`** works with any agent that has the Kopai connector or can
  run Node.
- **`claude-skills/`** needs features only Claude has.
- **`oncall-skills/`** is a stopgap until Kopai is part of Anthropic's own
  on-call offering in Claude Tag. Retiring it means deleting the folder,
  removing it from the manifest and bumping the version; admins then
  delete the watch routines and bundle instructions it set up.

See [`plugins/kopai/README.md`](plugins/kopai/README.md) for what the
plugin does for users.

## Releases

PRs merge to `main`, and a merge reaches users straight away: Tessl
publishes the portable skills that changed, and the skills CLI installs
from `main`, the default branch. So:

- a PR that changes `plugins/kopai/` bumps `version` in every manifest,
  and a changed skill that has a `metadata.version` in its `SKILL.md`
  bumps that too (CI checks both, and that the manifests agree);
- anything the change needs from Kopai's MCP server or API is deployed to
  production before the merge;
- only skills maintainers (`CODEOWNERS`) can approve.

The Claude Directory follows the `release` branch instead, so a merge
reaches Anthropic's review only when someone releases it. When a merge to
`main` changes `plugins/kopai/`, CI (`release-pr.yml`) opens a release PR
from `main` into `release`, or updates the open one; a merge that changes
nothing in there doesn't. CI never merges it. A release is a maintainer
merging that PR:

- Check the Directory portal first, and don't merge while an appeal is
  open or the plugin is with a reviewer. The Directory scans the newest
  commit on `release` as a new version, and a new version replaces the
  one under appeal.
- Merge with "Create a merge commit", not squash or rebase, so the next
  release PR shows only what's new.
- The PR's head is `main` itself, so later merges join it and go out as
  one Directory version. Every PR bumps its versions, so `main` can be
  released whenever the PR is open.
- Nobody pushes to `release` directly. A ruleset blocks force pushes and
  deleting it. If `release` still gets a commit that `main` doesn't have
  (a direct push, a squash or a rebase), the release PR job fails until a
  PR from `release` into `main`, merged with a merge commit, brings it
  over.

OpenAI's plugin directory (ChatGPT and Codex) reads neither branch: it
takes an upload. To release there, build the ZIP with
`scripts/openai-zip.sh <out.zip>`, which packs only what OpenAI should see
and only files git tracks, then upload it at
<https://platform.openai.com/plugins> and submit it for review.

## Tessl

The skills in `tessl/skills.json` are also published to
[Tessl](https://tessl.io) as `kopai/<skill>`, one package each, so existing
`tessl install kopai/root-cause-analysis` users keep getting updates: the
three portable skills, and `create-live-page`, whose `compatibility` field
says it needs Claude. Nothing Tessl-specific ships in the plugin:
`scripts/tessl-stage.mjs` builds each package in a temporary folder, the
skill under `skills/<skill>/` with a manifest made from its `SKILL.md` (its
description, and its `metadata.version` as the Tessl version), and CI's
`scripts/tessl-check-packages.sh` checks that the package holds every file
of the skill. `publish-skills.yml` publishes on
every merge to `main` that changes one, and skips versions Tessl already
has.

## Try a change locally

```bash
claude --plugin-dir plugins/kopai
npx --yes @anthropic-ai/claude-code@2.1.322 plugin validate --strict plugins/kopai
node scripts/check-manifests.mjs --base origin/main
scripts/eval.sh --runs 1 --ablation none --allow-tools Bash --judge-model sonnet
```

Evals make real model calls; on a PR, add the `run-evals` label to run them
in CI (three runs per case). See [`evals/kopai/README.md`](evals/kopai/README.md).

## License

Apache-2.0 ([`LICENSE`](LICENSE)), copyright Reactor Studio. The on-call
skills are adapted from Anthropic's
[On-Call Kit](https://github.com/anthropics/oncall-kit); see
[`plugins/kopai/NOTICE`](plugins/kopai/NOTICE). Each on-call skill folder
carries its own `LICENSE.txt`, because the skills CLI installs single skill
folders.
