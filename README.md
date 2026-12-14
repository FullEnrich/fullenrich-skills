# FullEnrich MCP — B2B contact enrichment for AI agents

[![License: MIT](https://img.shields.io/github/license/FullEnrich/fullenrich-skills)](./LICENSE)
[![Version](https://img.shields.io/github/v/tag/FullEnrich/fullenrich-skills?label=version)](./CHANGELOG.md)

[FullEnrich](https://fullenrich.com) finds verified B2B contact data (emails and mobile phone numbers) through waterfall enrichment across 25+ data providers. This repository is the official FullEnrich integration for AI agents: a remote MCP server and a Claude Code plugin with 10 guided skills for prospecting, enrichment, outreach, and recruiting.

## Install

### Claude web and desktop

Open [FullEnrich in the Claude directory](https://claude.ai/directory/fullenrich-mcp), click **Connect to Claude**, and authorize your FullEnrich account. Start a new chat and ask Claude to check your FullEnrich credits.

### Claude Code

Install the plugin to connect the MCP server and add the 10 skills:

```
/plugin marketplace add FullEnrich/fullenrich-skills
/plugin install fullenrich@fullenrich
```

### Cursor local install

Cursor loads root Agent Plugins from `~/.cursor/plugins/local`. Clone this repository directly into the local plugin directory:

```sh
mkdir -p ~/.cursor/plugins/local
git clone https://github.com/FullEnrich/fullenrich-skills ~/.cursor/plugins/local/fullenrich
```

Alternatively, copy the complete repository directly into `~/.cursor/plugins/local/fullenrich`.

Restart Cursor or run `Developer: Reload Window`, then verify that the 10 skills and the `fullenrich` MCP server appear. The package is not yet listed in the Cursor Marketplace.

FullEnrich is published in the official MCP Registry under `io.github.FullEnrich/fullenrich`. The public distribution repository linked by the Registry is this repository; the hosted MCP implementation remains private.

### Gemini CLI

After this package is released, install the extension from the public repository:

```sh
gemini extensions install https://github.com/FullEnrich/fullenrich-skills
```

Gemini CLI loads the remote MCP server and the 10 skills. Authenticate with FullEnrich on the first MCP connection. The package is not yet listed in the Gemini CLI extension gallery; gallery discovery also requires the `gemini-cli-extension` GitHub topic.

Antigravity CLI can convert the installed extension, including its skills and MCP configuration, into a native plugin:

```sh
agy plugin import gemini
```

### Hermes Agent

Install the portable plugin, then configure OAuth through Hermes:

```sh
hermes plugins install FullEnrich/fullenrich-skills --no-enable
hermes plugins enable fullenrich
hermes mcp add fullenrich --url https://mcp.fullenrich.com/mcp --auth oauth
```

The explicit MCP configuration enables OAuth for the server named `fullenrich` and takes precedence over the portable package entry. Complete sign-in with your FullEnrich account. The plugin is submitted separately to the Hermes catalog; repository installation does not imply catalog acceptance.

The package marks the `fullenrich` server `trust: untrusted` in `plugin.json`, so Hermes asks you before each tool call that is not annotated read-only. The `hermes mcp add` step above replaces the package's server entry, trust included. To keep the approval prompts, set `trust: untrusted` on the `fullenrich` MCP server in your active Hermes configuration.

Start with `get_credits`, then request a search preview. Review the estimated credit cost and approve the scope before enrichment or export. Read-only tool annotations do not guarantee that an action is free.

**Data and permissions:** MCP requests go to FullEnrich's hosted service. Contact identifiers, submitted contacts and search filters are sent when needed by the requested operation. OAuth credentials are managed by Hermes; this package contains no credentials, local executable code, background process or telemetry implementation. Skills can ask the assistant to read user-selected CSV files or use separately connected tools. CRM writes and message delivery require those separate connectors and explicit user authorization. FullEnrich enrichment and exports can consume account credits; see [pricing](https://fullenrich.com/pricing) and [privacy](https://fullenrich.com/privacy-policy).

### Other Agent Plugins clients

The repository root follows Agent Plugins 1.0. Point a compatible client's local plugin loader at this directory. Installation remains client-specific.

### MCP only

Connect the public endpoint from any MCP-compatible client:

```
https://mcp.fullenrich.com/mcp
```

On first use, authenticate with your FullEnrich account (OAuth). You need a FullEnrich workspace with credits.

## Capability boundary

FullEnrich MCP searches B2B people and companies, enriches contacts, and exports results as CSV or JSON. It has no CRM write tools.

The `full-crm` skill can orchestrate a separately connected CRM MCP. It checks field mapping and duplicates, then requires explicit confirmation before the separate CRM connector creates or updates records.

## Data sources, legal basis, and opt-out

FullEnrich returns business contact details for named people, so here is where that data comes from and how to be removed from it.

- **Where the data comes from.** Third-party B2B data providers. FullEnrich queries 25+ of them in a waterfall and does not collect the data directly from the people listed.
- **Legal basis.** FullEnrich processes this data on the basis of its legitimate interest, as set out in its [privacy policy](https://fullenrich.com/privacy-policy).
- **How a listed person opts out.** Anyone can object to the processing or ask for deletion at any time, through the form at [fullenrich.com/optout](https://fullenrich.com/optout) or by email at [support@fullenrich.com](mailto:support@fullenrich.com).

## Why FullEnrich

- **Waterfall enrichment across 25+ providers.** Each contact is looked up provider by provider until a verified email or phone number is found. Coverage is higher than any single data source.
- **Credits refunded on invalid data.** You pay for a verified contact, not a query. If a contact comes back invalid, the credits are refunded.
- **Free preview, paid enrichment.** Search previews are free (within the MCP preview limit). Exporting search results and enriching contacts cost credits: about 1 credit per email found, 10 per phone found. The skills always state the estimated cost before spending.
- **Remote MCP server with OAuth 2.1.** No API key to copy around. The server at `https://mcp.fullenrich.com/mcp` uses the standard OAuth 2.1 flow and works from any MCP client (Claude, Cursor, Windsurf, custom agents).

## Skills

| Skill | What it does |
|---|---|
| `full-prospecting` | Find and enrich B2B contacts matching an ICP (title, industry, location, company size) |
| `full-csv` | Bulk-enrich a CSV of contacts with verified emails and phone numbers |
| `full-signups` | Find the business profile behind personal-email signups (event registrations, product signups), then work emails and a follow-up draft on request |
| `full-outreach` | Draft hyper-personalized cold emails, LinkedIn DMs, and call scripts from enriched data |
| `full-sequence` | Design and deploy multi-touch outreach sequences |
| `full-meeting` | Brief before a meeting: profile, company context, talking points |
| `full-talent` | Search for people who match a role's criteria and enrich their contact details. Search only: no scoring, ranking, or screening |
| `full-lookalike` | Find people similar to a given LinkedIn profile (ICP expansion) |
| `full-org` | Map a company's team structure and identify who to contact |
| `full-crm` | Coordinate a separately connected CRM MCP, with explicit confirmation before any create or update |

Invoke them directly (e.g. `/full-prospecting`) or just describe what you want and Claude picks the right skill.

## Example prompts

- "Find me 20 VP Sales in Software Development companies in France, enrich their emails"
- "Enrich this CSV with emails and phones"
- "These people registered for our event with personal Gmail addresses. Find their professional profiles"
- "I have a call with [name] at [company] tomorrow, brief me"
- "Map the org chart of [company] and tell me who to talk to"

## What's in this repo

- `plugin.json` — portable Agent Plugins 1.0 manifest
- `mcp.json` — portable MCP connection for `https://mcp.fullenrich.com/mcp`
- `server.json` — MCP Registry metadata for the live `io.github.FullEnrich/fullenrich` listing, including this public distribution repository for client display and review
- `gemini-extension.json` — Gemini CLI extension manifest
- `.claude-plugin/plugin.json` — plugin manifest
- `.claude-plugin/icon.png` — plugin icon
- `.claude-plugin/marketplace.json` — self-hosted plugin marketplace
- `.mcp.json` — connects the FullEnrich MCP server (`https://mcp.fullenrich.com/mcp`)
- `skills/` — the 10 skills
- `fullenrich-mcp-documentation.md` — MCP server tool reference

## Links

- [FullEnrich](https://fullenrich.com)
- [Help center](https://help.fullenrich.com)
- [Pricing](https://fullenrich.com/pricing)
- [Documentation](https://docs.fullenrich.com)
- [Privacy policy](https://fullenrich.com/privacy-policy)
- [Opt-out form](https://fullenrich.com/optout)
- [Trust Center](https://fullenrich.com/trust)
- [Support](mailto:support@fullenrich.com)
- [MCP server reference](./fullenrich-mcp-documentation.md)
