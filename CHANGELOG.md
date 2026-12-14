# Changelog

## Unreleased

- Add `full-signups`: reverse email lookup for personal-email signups (event registrations, product signups), with work emails and a follow-up draft on request

## 1.1.2 — 2026-11-30

- Mark the `fullenrich` MCP server `trust: untrusted` for Hermes (`extensions.com.nousresearch.hermes` in `plugin.json`), so Hermes asks the user before each tool call that is not annotated read-only
- Document Hermes Agent installation in the README, including how to keep the approval prompts after the OAuth step

## 1.1.1 — 2026-11-25

- Replace the instruction about other enrichment vendors in the shared reference with a plain scope line
- Limit `full-talent` to search and contact lookup: no scoring, ranking, tiers, or screening of job candidates
- Keep `full-lookalike` similarity ordering to sales and partnership targeting; hiring requests go to `full-talent`
- State where contact data comes from, the legal basis, and how a listed person opts out (README, shared reference, MCP documentation, plugin description)
- Add `privacyPolicyUrl` and a PNG icon to the Claude plugin manifest

## 1.1.0 — 2026-10-27

- Rewrite all 9 skills following Anthropic/OpenAI agent skills best practices
- Remove persona blocks, level metadata, and example sections from all skills
- Add shared MCP reference (shared/fullenrich-reference.md) with tool names, response schema, statuses, and business rules
- Add sync script (scripts/sync-references) to keep per-skill reference copies identical
- Add OpenAI Codex/ChatGPT compatibility manifests (agents/openai.yaml per skill)
- Add extensions.com.openai.interface to plugin.json
- Add trigger/no-trigger eval files for all 9 skills (evals/)
- Add CI tests for reference sync, OpenAI manifests, description length, and persona/level guards
- Separate free polling/job exports from paid search exports and keep approval scoped to the agreed work
- Export completed enrichments by their returned job ID; keep single-contact meeting enrichment targeted to the identified person
- Clarify that workflow and tone preferences do not authorize extra spending or bypass suppression rules
- Shorten skill instructions while preserving spending, suppression, and approval constraints

## 1.0.4 — 2026-08-27

- Link the public FullEnrich distribution repository from `server.json` for GitHub Copilot review and display
- Correct the README to reflect the live official MCP Registry listing

## 1.0.3 — 2026-08-11

- Correct the MCP Registry name to the case-sensitive GitHub organization namespace `io.github.FullEnrich/fullenrich`
- Add a version-locked GitHub Actions OIDC workflow for validating and publishing tagged releases
- Honor explicit opt-out, suppression, and do-not-contact signals in outreach workflows
- Require a final deployment confirmation before any sequencer mutation
- Remove internal implementation plans from the public package

## 1.0.2 — 2026-08-10

- Add the portable Agent Plugins and MCP Registry package
- Add the Gemini CLI extension manifest
- Align skill metadata with Agent Skills and clarify the separate CRM connector boundary

## 1.0.1 — 2026-07-08

- Fix provider count in plugin manifest (25+ data providers, aligned with README)
- Add MIT license

## 1.0.0 — 2026-07-07

- Initial release as an installable Claude plugin
- Plugin manifest (`.claude-plugin/plugin.json`) and self-hosted marketplace (`.claude-plugin/marketplace.json`)
- Auto-connects the FullEnrich MCP server (`https://mcp.fullenrich.com/mcp`) via `.mcp.json`
- 9 skills in `SKILL.md` format: full-prospecting, full-csv, full-outreach, full-sequence, full-meeting, full-talent, full-lookalike, full-org, full-crm
