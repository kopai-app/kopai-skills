# Contributing

1. **Branch and open a PR.** Nobody pushes to `main`: a merge is a release.
2. **Put the skill in the right folder.** `plugins/kopai/skills/` if it
   works on any platform, `plugins/kopai/claude-skills/` if it needs a
   Claude-only feature, `plugins/kopai-oncall/skills/` only for the Claude
   Tag on-call workflow. Each plugin stays under 500 KiB of text (images
   don't count), the Claude Directory's limit for an organization that
   isn't verified; CI checks it.
3. **Never move `plugins/kopai/skills/` or `plugins/kopai-oncall/skills/`,
   or rename a skill folder in them.**
   Every `npx skills add` install records the path to each `SKILL.md`, so
   a move stops those installs from updating. Retire a skill by deleting
   it instead.
4. **Write the description for routing.** Say when to use the skill and
   when to use a neighbour instead. A general question ("why is my API
   slow") must not fire an on-call skill; `evals/kopai/plain-slow-api`
   guards that.
5. **Bump `version`** in every manifest of the plugin you changed (patch for
   fixes and wording, minor for a new skill or behaviour, major for a
   removed skill), and `metadata.version` in the `SKILL.md` of every skill
   you changed that has one: it is the Tessl version. CI fails without
   either.
6. **Deploy first.** If the change calls a Kopai tool or API that isn't in
   production yet, it waits.
7. **Run the evals** for skills you touched, locally or with the
   `run-evals` label, and say in the PR how many runs passed.
8. **A new skill for Tessl** gets a `metadata.version` and a one-line
   `description` in its `SKILL.md` (and a `compatibility` line if it needs
   a particular agent), and its folder in `tessl/skills.json`, relative to
   `plugins/kopai`.
9. **Keep the README honest.** A new write, a new download from npm or a
   new MCP tool goes in the plugin's `README.md` under "Data and privacy".

Validate before pushing:

```bash
npx --yes @anthropic-ai/claude-code@2.1.322 plugin validate --strict plugins/kopai
npx --yes @anthropic-ai/claude-code@2.1.322 plugin validate --strict plugins/kopai-oncall
node scripts/check-manifests.mjs --base origin/main
```

## Licensing

The on-call skills are adapted from Anthropic's
[On-Call Kit](https://github.com/anthropics/oncall-kit) under Apache-2.0,
which comes with obligations:

- **Keep the headers.** A file with Anthropic's `Copyright` and
  `SPDX-License-Identifier` lines keeps them, and keeps its note saying
  what Reactor Studio changed. Update the note when you change what it
  describes.
- **Mark new adaptations.** A file that takes text or structure from the
  kit gets both copyright lines, the SPDX line and such a note, and a line
  in `plugins/kopai-oncall/NOTICE`.
- **Every on-call skill folder has a `LICENSE.txt`**, a copy of
  `plugins/kopai/LICENSE`, because the skills CLI installs single skill
  folders. CI checks the copies, the root `LICENSE` and
  `plugins/kopai-oncall/LICENSE` against it.
