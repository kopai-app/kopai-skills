# Kopai

A plugin for investigating production issues with your OpenTelemetry
traces, logs and metrics in [Kopai](https://kopai.app). It works in
Claude Code, on claude.ai and in Claude Tag (Claude in your Slack
channels), and in Grok Build and Cursor, with the skills in `skills/`
(see "Use it in Grok Build or Cursor"). To have Claude go on call with your team in Claude Tag,
add the separate `kopai-oncall` plugin (see "On-call in Claude Tag").

Claude investigates, proposes and verifies; people decide and act. The
plugin never changes a system it monitors. It writes only what you ask
for, such as a dashboard, a Claude page, instrumentation code in your
application, or a Kopai alert rule. "Data and privacy" below lists every
write.

## What's in it

**Investigation and instrumentation** (`skills/`):

| Skill                  | What it does                                                                                                  |
| ---------------------- | ------------------------------------------------------------------------------------------------------------- |
| `root-cause-analysis`  | Investigates errors, latency and failing services from live telemetry, through the Kopai connector or the SDK |
| `create-dashboard`     | Builds a Kopai dashboard from metrics, logs and traces                                                        |
| `otel-instrumentation` | Instruments an application with OpenTelemetry and checks the telemetry against a local Kopai                  |

**Claude pages** (`claude-skills/`):

| Skill              | What it does                                                                                                                                         |
| ------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| `create-live-page` | A Claude page that charts Kopai data live for each viewer, from their own claude.ai Kopai connector (not from Slack, where pages are snapshots only) |

The plugin declares the Kopai MCP server (`https://api.kopai.app/v2/mcp`).
It gives Claude:

- `query` and `metrics_discover`, for traces, logs and metrics;
- on a workspace with Kopai alerting, five read-only alert tools:
  `alerts_list`, `alert_get`, `alert_history`, `alert_rules_list` and
  `alert_rule_backtest`;
- through a Claude Tag channel's `agent` token, `alert_rule_create`, only
  when a Kopai owner gave the token the grant "may create alert rules";
- through your own sign-in, when you are a Kopai owner or admin, three
  alert write tools: `alert_rule_create`, `alert_rule_update` and
  `alert_rule_set_enabled` (create, change, pause and resume rules).

The skills never change or pause a rule: they never call
`alert_rule_update` or `alert_rule_set_enabled`, even when your sign-in
offers them. The channel's `agent` token can never change or pause a
rule. Outside the skills, Claude can use your sign-in's write tools when
you ask it to, as you.

## Use it in Claude Code or on claude.ai

Install `kopai` from the Claude Directory: run `/plugin directory` in
Claude Code, or add it on claude.ai under **Customize › Plugins**, which
syncs it to Claude Code. Claude Code connects to hosted Kopai through the
plugin's MCP server and asks you to sign in the first time; there you act
as yourself.

Then ask in your own words: "why is checkout slow since this morning?",
"chart p95 latency for the payments service", "add tracing to this
service".

## Use it in Grok Build or Cursor

Install `kopai` from xAI's plugin marketplace in Grok Build, or from the
Cursor Marketplace in Cursor. Either gets the Kopai MCP server and the
three skills in `skills/`; the Claude pages need Claude and are not
included. The agent asks you to sign in to Kopai the first time it uses
the MCP server, and then acts as you:

- `query` and `metrics_discover`, and on a workspace with Kopai alerting
  the five read-only alert tools listed above;
- when you are a Kopai owner or admin, `alert_rule_create`,
  `alert_rule_update` and `alert_rule_set_enabled`. No skill calls the
  last two; the agent uses them only when you ask it to.

`create-dashboard`, and `root-cause-analysis` in code mode, run code with
the Kopai SDK and CLI rather than the MCP server. For your hosted
workspace they need a Kopai token in a `.kopairc` file: create a CLI
token at <https://app.kopai.app/tokens>, run `npx @kopai/cli login` once
in the project and paste it at the prompt (add `--global` to keep it out
of the project). `otel-instrumentation` tests against a local Kopai it
starts itself and needs no token. See "Data and privacy".

## On-call in Claude Tag

The on-call workflow is a separate plugin, `kopai-oncall`
([`plugins/kopai-oncall`](https://github.com/kopai-app/kopai-skills/tree/main/plugins/kopai-oncall)
in this repository). It triages Kopai alerts in your Slack alert channel,
proposes alert rules, verifies fixes and writes the weekly handoff. It
needs this plugin alongside it, for the Kopai MCP server and the
investigation skills. Up to version 0.2.0 the on-call skills were part of
this plugin, so a Claude Tag bundle that has only `kopai` needs
`kopai-oncall` added, or Claude stops triaging alerts with them. Kopai's docs walk through the setup:
<https://kopai.app/docs/claude-on-call/>. Without Claude Tag, Claude can
check your alerts on a schedule instead:
<https://kopai.app/docs/claude-scheduled-checks/>.

## Data and privacy

The plugin sends requests to Kopai's MCP server at
`https://api.kopai.app/v2/mcp`, with your sign-in or the credential your
admin configured. It reads telemetry and alerts from your Kopai workspace.
Signing in goes through Kopai's OAuth server, Supabase Auth at
`https://nfvdykzjzxurucsdbioo.supabase.co/auth/v1`, and Kopai's consent
page at `https://app.kopai.app/oauth/consent`; your agent registers itself
as an OAuth client there the first time.

It writes only:

- the Claude pages you ask for;
- a Kopai dashboard, when you ask `create-dashboard` or
  `root-cause-analysis` for one;
- your application's code and dependencies, when you ask
  `otel-instrumentation` to instrument it;
- in code mode (`create-dashboard`, and `root-cause-analysis` for
  loop-heavy questions), a short TypeScript script in your project and
  `@kopai/sdk` in its `package.json` and lockfile;
- `.kopairc`, only when you run `npx @kopai/cli login` yourself;
- with a Claude Tag channel's `agent` token and its opt-in, the Kopai
  alert rules a person approved in the thread;
- with your own sign-in as a Kopai owner or admin, the alert rules you
  ask Claude to create, change, pause or resume.

Kopai's privacy policy: <https://kopai.app/privacy/>.

Some skills run code where the agent can run Node (Claude Code, a Claude
Tag sandbox, Grok Build or Cursor) and download packages to do so, from the
public npm registry unless noted:

- `create-dashboard`: `@kopai/cli`, to read the dashboard schema and your
  metrics before it builds anything, then `@kopai/sdk` and `tsx` to create
  the dashboard;
- `root-cause-analysis` code mode, only for questions that need many
  queries in a loop: `@kopai/sdk`, `tsx` and, as a fallback, `@kopai/cli`;
- `otel-instrumentation`: `@kopai/app` (a local Kopai to test against, on
  ports 4318 and 8000), `@kopai/cli`, and the OpenTelemetry packages for
  your language, from that language's package registry (npm, PyPI, Maven
  Central, the Go module proxy, NuGet and so on). For the Java agent it
  points to OpenTelemetry's own instructions and downloads nothing itself.

The scripts call Kopai's query API: in a Claude Tag sandbox at
`https://api.kopai.app/v2`, with the channel's credential; elsewhere at
the URL and with the token in a `.kopairc` file in the project or your
home directory, the same file the Kopai CLI uses.

## Troubleshooting

- **Claude doesn't use Kopai, or says it has no Kopai tools.** The
  plugin's Kopai connection isn't signed in. In Claude Code, run `/mcp`,
  select `kopai` and sign in. On claude.ai, connect Kopai on the plugin's
  Connectors tab. In Grok Build or Cursor, check that the `kopai` plugin
  is installed and trusted, then sign in when the agent asks.
- **A question comes back with no data, though your services send
  telemetry.** Check the time window first, then the names: the column is
  `service.name`, not `ServiceName`, and a span's `StatusCode` is `Error`,
  not `ERROR`. A wrong name matches nothing instead of failing.
- **A script can't reach Kopai, or gets 401.** Code mode reads the `url`
  and `token` from `.kopairc` in the project or your home directory. Check
  both. For your hosted workspace, create a CLI token at
  <https://app.kopai.app/tokens> and run `npx @kopai/cli login`; for a
  local Kopai, start it with `npx @kopai/app start`.
- **A script fails while downloading packages.** Code mode needs Node.js
  and the public npm registry. Claude Tag's default "Limited access"
  sandbox reaches the npm registry; a stricter environment needs it added.

## Support

- **Questions and bugs:** open an issue at
  <https://github.com/kopai-app/kopai-skills/issues>, with the `version`
  from `.claude-plugin/plugin.json`, `.cursor-plugin/plugin.json` or
  `.grok-plugin/plugin.json` (they match). You can also email
  <hello@kopai.app>.
- **Security problems:** don't open a public issue. Report them privately
  as the [security policy](https://github.com/kopai-app/kopai-skills/security/policy)
  describes.
