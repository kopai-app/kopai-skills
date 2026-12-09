# Kopai On-call

On-call for [Kopai](https://kopai.app) in Claude Tag (Claude in your
Slack channels). Claude triages Kopai alerts in your alert channel,
proposes alert rules, verifies fixes and writes the weekly handoff.

Install it with the `kopai` plugin. That plugin brings the Kopai MCP
server and the investigation skills the on-call skills build on, such as
`root-cause-analysis` and its query library
([`plugins/kopai`](https://github.com/kopai-app/kopai-skills/tree/main/plugins/kopai)).

Claude investigates, proposes and verifies; people decide and act. The
plugin never changes a system it monitors. "Data and privacy" below lists
every write.

## What's in it

| Skill                    | What it does                                                                                                                                  |
| ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `kopai-oncall-setup`     | `@Claude set up Kopai on-call here`: checks Kopai is reachable and as whom, then creates the watch routine for the alert channel on your yes  |
| `kopai-oncall-playbooks` | Optional, later: five gated phases that baseline every service, mine past incidents into playbooks in your on-call repo, set policy, validate |
| `kopai-triage`           | Investigates an alert or incident: reads a Kopai alert by its event id, queries Kopai, and posts a diagnosis with evidence and a proposed fix |
| `kopai-verify-fix`       | After a human ships a fix, re-runs the incident's queries at three checkpoints and reports whether the signal is back to baseline             |
| `kopai-handoff`          | The weekly on-call handoff, including each key service's week-over-week health from Kopai                                                     |
| `kopai-weather`          | An optional status report that posts only when something changes                                                                              |
| `kopai-evidence-page`    | On request, a snapshot page of the evidence for one incident, linked to Kopai's incident page                                                 |

## How Claude handles a Kopai alert

1. Kopai posts a FIRING card to your private alert channel; Claude's watch
   routine picks it up.
2. Claude takes the event id from the card's incident link and reads the
   alert with `alert_get`: what fired, the value against the threshold,
   and the query behind it.
3. It investigates with Kopai queries and replies in the thread, briefly:
   the state and how long it has lasted, the observed value against the
   threshold, the likely cause, what to look at first, and "Full evidence
   in Kopai (workspace login required)". The reply stands on its own for
   people without a Kopai login; ask for details to get the full
   diagnosis.
4. Afterwards it asks whether a rule would have caught the incident
   earlier, and proposes one as a link to Kopai's rule editor with the
   rule pre-filled and its backtest.

Alerts from other tools (Alertmanager, Grafana, a pager) are triaged with
Kopai's telemetry too, and Claude says they did not come from Kopai.

The skills never change or pause a rule: they never call
`alert_rule_update` or `alert_rule_set_enabled`, and link Kopai's rule
editor instead, where an owner or admin makes the change.

## Where your team's knowledge lives

The plugin ships the method, and triage works without anything else. A
team that wants more can keep its knowledge in an **on-call repo** it
owns, which the optional `kopai-oncall-playbooks` skill fills in:

- `ONCALL-RULES.md`: the standing rules (copied from the plugin)
- `ONCALL.md`: your policy: paging thresholds, severity, routing, and how
  alert rules are proposed and installed
- `STACK.md`: which tools are connected, and how Kopai is connected
- `BASELINES.md`: each service's normal range, measured from Kopai
- `playbooks/`: triage playbooks mined from your own incidents
- `lessons.md` and `paging-log.md`: what Claude learns and decides

Plugin updates never touch these files, and Claude's improvements to your
playbooks arrive as pull requests to your repo. In Claude Tag, a Claude
admin adds the repo to the `kopai` bundle; the setup guide says how.

## Set it up

**Connect Kopai with an agent token, not by signing in.** Anthropic's
guidance: "Anyone in a channel where the connector applies can use it
through Claude, so connect a dedicated identity you control rather than
your personal login." If Kopai is connected with someone's own login,
everyone in the channel acts as them, and Claude says so on its first
alert.

1. **Kopai › Alerting › Targets:** Add to Slack, choosing the alert channel.
2. **Kopai › Tokens:** create an `agent` token. To let Claude create rules a
   person approved, an owner switches on "may create alert rules".
3. **Claude › Organization settings › Claude Tag › Bundles** (an Owner, or
   a Claude Tag Admin): a bundle named `kopai` with
   - a Custom connector → **Bearer**, Allowed websites `api.kopai.app`,
     holding the token (**Copy setup link for another admin** lets the
     Kopai admin paste it directly; the token never goes into Slack);
   - the `kopai` and `kopai-oncall` plugins;
   - the Instructions text in the setup guide;
   - **Where it applies:** the alert channel.
4. **In the alert channel,** as a top-level message:
   `@Claude set up Kopai on-call here`. Claude checks it can reach Kopai
   and creates the watch routine when you say yes.
5. **Kopai › Alerting › Targets › Send test message.** Claude answers it in
   its thread with a health check; that reply means onboarding worked.

Don't put the connector on the Connectors tab (it would apply in every
channel), and remove any Kopai sign-in (an MCP Connector) in the channel.
Slack Connect channels are not supported. The full guide, with the
Instructions text, the message to send your admins, the fallbacks for
getting the plugins and the known limits, is
`skills/kopai-oncall-setup/references/tag-setup.md`. Kopai's docs walk
through the same setup: <https://kopai.app/docs/claude-on-call/>.

## Data and privacy

The on-call skills reach Kopai through the `kopai` plugin's MCP server at
`https://api.kopai.app/v2/mcp`, with the credential your admin configured
for the channel; that plugin's README lists its tools. They read
telemetry and alerts from your Kopai workspace. They also read from the
other tools your team connected to the channel and listed in the on-call
repo's `STACK.md`, such as GitHub (code owners, pull requests, deploys), a
pager (PagerDuty or similar), a feature-flag tool, or another metrics or
log tool. They only read from these tools, except to send a page (below).

It writes only:

- to your on-call repo, your Slack channels, and the Claude pages or
  Slack canvases you ask for;
- a page through your team's pager, when an alert meets the paging
  criteria in your `ONCALL.md`;
- with the `agent` token's opt-in, new Kopai alert rules that a person
  approved in the thread.

Kopai's privacy policy: <https://kopai.app/privacy/>.

## Troubleshooting

- **Claude has no Kopai tools in the alert channel.** The `kopai` bundle
  doesn't apply to the channel, or lacks the connector or the `kopai`
  plugin. Check its **Where it applies** and its contents (step 3 above).
- **On-call in Claude Tag doesn't answer an alert.** Press **Send test
  message** in Kopai › Alerting › Targets. If Claude doesn't answer it,
  follow "Verifying it worked" in
  `skills/kopai-oncall-setup/references/tag-setup.md`.

## Support

- **Questions and bugs:** open an issue at
  <https://github.com/kopai-app/kopai-skills/issues>, with the `version`
  from `.claude-plugin/plugin.json`. You can also email
  <hello@kopai.app>.
- **Security problems:** don't open a public issue. Report them privately
  as the [security policy](https://github.com/kopai-app/kopai-skills/security/policy)
  describes.

## Credits

The on-call setup, triage, handoff and weather skills, the templates and
the standing rules are adapted from Anthropic's
[On-Call Kit](https://github.com/anthropics/oncall-kit) (Apache-2.0). See
`NOTICE` for what changed.
