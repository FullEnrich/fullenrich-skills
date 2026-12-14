# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "yaml"

class DistributionContractTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  PORTABLE_FILES = %w[
    plugin.json
    mcp.json
    server.json
    gemini-extension.json
    assets/fullenrich-icon.svg
    SECURITY.md
  ].freeze
  JSON_MANIFESTS = %w[plugin.json mcp.json server.json gemini-extension.json].freeze
  PACKAGE_JSON_MANIFESTS = (JSON_MANIFESTS + %w[
    .claude-plugin/plugin.json
    .claude-plugin/marketplace.json
  ]).freeze
  VERSIONED_MANIFESTS = %w[
    plugin.json
    server.json
    gemini-extension.json
    .claude-plugin/plugin.json
  ].freeze
  EXPECTED_SKILLS = %w[
    full-crm
    full-csv
    full-lookalike
    full-meeting
    full-org
    full-outreach
    full-prospecting
    full-sequence
    full-signups
    full-talent
  ].freeze
  AGENT_SKILLS_FRONTMATTER_KEYS = %w[
    allowed-tools
    compatibility
    description
    license
    metadata
    name
  ].freeze
  MCP_ENDPOINT = "https://mcp.fullenrich.com/mcp"
  PACKAGE_VERSION = "1.1.2"
  AGENT_PLUGIN_SCHEMA = "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"
  AGENT_PLUGIN_MCP_SCHEMA = "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json"
  MCP_REGISTRY_SCHEMA = "https://static.modelcontextprotocol.io/schemas/2025-12-11/server.schema.json"
  PUBLIC_REPOSITORY = {
    "url" => "https://github.com/FullEnrich/fullenrich-skills",
    "source" => "github",
    "id" => "1184562208"
  }.freeze
  CRM_TARGET = /(?:CRMs?|HubSpot|Salesforce|Attio|Pipedrive)/i
  DIRECT_CRM_ACTION = /(?:
    sync(?:s|ed|ing)? |
    push(?:es|ed|ing)? |
    writ(?:e|es|ten|ing) | wrote |
    send(?:s|ing)? | sent |
    sav(?:e|es|ed|ing) |
    creat(?:e|es|ed|ing) |
    updat(?:e|es|ed|ing) |
    upsert(?:s|ed|ing)? |
    insert(?:s|ed|ing)? |
    import(?:s|ed|ing)? |
    export(?:s|ed|ing)?
  )/ix
  DIRECT_CRM_CLAIMS = [
    /\b(?:directly|straight)\s+(?:to|into)\s+(?:an?\s+|the\s+|your\s+)?#{CRM_TARGET}\b/i,
    /\b#{DIRECT_CRM_ACTION}\b.{0,80}\b(?:directly\s+|straight\s+)?(?:to|into|in|with)\s+(?:an?\s+|the\s+|your\s+)?#{CRM_TARGET}\b/i,
    /\b#{CRM_TARGET}\b.{0,40}\b(?:sync|syncs|write|writes|writing|push|pushes|create|creates|creation|update|updates|upsert|insert)\b/i
  ].freeze

  def test_portable_distribution_files_exist
    PORTABLE_FILES.each do |relative_path|
      assert_path_exists relative_path
    end
  end

  def test_exactly_the_expected_ten_skills_exist
    actual_skills = Dir[File.join(ROOT, "skills", "*", "SKILL.md")]
      .map { |path| File.basename(File.dirname(path)) }
      .sort

    assert_equal EXPECTED_SKILLS, actual_skills
  end

  def test_all_skill_frontmatter_uses_only_agent_skills_standard_keys
    unsupported_keys = EXPECTED_SKILLS.each_with_object({}) do |skill_name, result|
      extra_keys = skill_frontmatter(skill_name).keys.map(&:to_s) - AGENT_SKILLS_FRONTMATTER_KEYS
      result[skill_name] = extra_keys unless extra_keys.empty?
    end

    assert_empty unsupported_keys,
      "Unsupported Agent Skills frontmatter keys: #{unsupported_keys.inspect}"
  end

  def test_package_json_manifests_parse
    PACKAGE_JSON_MANIFESTS.each do |relative_path|
      assert_path_exists relative_path
      assert_kind_of Hash, JSON.parse(File.read(File.join(ROOT, relative_path)))
    end
  end

  def test_versioned_package_manifests_use_the_same_release_version
    versions = VERSIONED_MANIFESTS.to_h do |relative_path|
      [relative_path, read_json(relative_path).fetch("version")]
    end

    assert_equal VERSIONED_MANIFESTS.to_h { |relative_path| [relative_path, PACKAGE_VERSION] }, versions
  end

  def test_changelog_documents_the_current_release
    assert_includes changelog, "## #{PACKAGE_VERSION} — 2026-11-30"
  end

  def test_plugin_uses_the_agent_plugins_schema_and_name
    plugin = read_json("plugin.json")

    assert_equal AGENT_PLUGIN_SCHEMA, plugin.fetch("$schema")
    assert_equal "fullenrich", plugin.fetch("name")
  end

  def test_package_manifests_do_not_claim_direct_crm_writes
    PACKAGE_JSON_MANIFESTS.each do |relative_path|
      claim = string_values(read_json(relative_path)).find { |value| direct_crm_claim?(value) }

      assert_nil claim, "#{relative_path} must not claim that FullEnrich writes directly to a CRM: #{claim.inspect}"
    end
  end

  def test_direct_crm_guard_recognizes_direct_write_claims
    claims = [
      "Route enriched contacts directly to Salesforce/HubSpot/CRM.",
      "Send enriched records into HubSpot.",
      "Push contacts to your CRM.",
      "Write contacts in Attio.",
      "Pipedrive sync is built in.",
      "Export contacts to Salesforce."
    ]

    claims.each do |claim|
      assert direct_crm_claim?(claim), "Expected direct CRM claim to be rejected: #{claim.inspect}"
    end
  end

  def test_direct_crm_guard_allows_truthful_file_export_claims
    allowed_claims = [
      "Export enriched contacts to CSV or JSON.",
      "Export Salesforce-ready records as CSV.",
      "Create a CSV for manual CRM import.",
      "Use a separately connected CRM MCP to import exported CSV files."
    ]

    allowed_claims.each do |claim|
      refute direct_crm_claim?(claim), "Expected portable file export claim to be allowed: #{claim.inspect}"
    end
  end

  def test_mcp_uses_the_agent_plugins_schema
    assert_equal AGENT_PLUGIN_MCP_SCHEMA, read_json("mcp.json").fetch("$schema")
  end

  def test_mcp_uses_streamable_http_at_the_public_endpoint
    fullenrich = read_json("mcp.json").dig("mcpServers", "fullenrich")

    assert_equal "streamable-http", fullenrich.fetch("type")
    assert_equal MCP_ENDPOINT, fullenrich.fetch("url")
  end

  def test_registry_manifest_uses_the_2025_12_11_schema
    assert_equal MCP_REGISTRY_SCHEMA, read_json("server.json").fetch("$schema")
  end

  def test_registry_manifest_points_copilot_reviewers_to_the_public_distribution_repository
    server = read_json("server.json")

    assert_equal PUBLIC_REPOSITORY, server.fetch("repository")
  end

  def test_registry_manifest_declares_the_expected_remote
    server = read_json("server.json")

    assert_equal "io.github.FullEnrich/fullenrich", server.fetch("name")
    assert_equal [{ "type" => "streamable-http", "url" => MCP_ENDPOINT }], server.fetch("remotes")
  end

  def test_gemini_extension_uses_the_remote_mcp_endpoint
    extension = read_json("gemini-extension.json")
    fullenrich = extension.dig("mcpServers", "fullenrich")

    assert_equal "fullenrich", extension.fetch("name")
    assert_equal({ "httpUrl" => MCP_ENDPOINT }, fullenrich)
  end

  def test_readme_links_to_the_privacy_policy
    assert_includes readme, "https://fullenrich.com/privacy-policy"
  end

  def test_readme_links_to_the_trust_center
    assert_includes readme, "https://fullenrich.com/trust"
  end

  def test_readme_lists_the_support_email
    assert_includes readme, "support@fullenrich.com"
  end

  def test_readme_defines_the_fullenrich_and_separate_crm_boundaries
    assert_includes readme,
      "FullEnrich MCP searches B2B people and companies, enriches contacts, and exports results as CSV or JSON."
    assert_includes readme, "separately connected CRM MCP"
    assert_includes readme, "explicit confirmation"
  end

  def test_readme_documents_portable_local_install_and_live_registry_status
    assert_includes readme, "Agent Plugins"
    assert_includes readme, "~/.cursor/plugins/local"
    assert_includes readme, "io.github.FullEnrich/fullenrich"
    assert_match(/published in the official MCP Registry/i, readme)
  end

  def test_readme_cursor_install_keeps_the_checkout_inside_the_plugin_root
    assert_includes readme,
      "git clone https://github.com/FullEnrich/fullenrich-skills ~/.cursor/plugins/local/fullenrich"
    assert_match(/copy the (?:complete )?repository (?:directly )?into `~\/.cursor\/plugins\/local\/fullenrich`/i, readme)
    refute_match(/\bln\s+-s\b|\bsymlinks?\b/i, readme)
  end

  def test_readme_documents_gemini_cli_install_and_gallery_status
    assert_includes readme,
      "gemini extensions install https://github.com/FullEnrich/fullenrich-skills"
    assert_includes readme, "gemini-cli-extension"
    assert_match(/not yet listed in the Gemini CLI extension gallery/i, readme)
    assert_includes readme, "`gemini-extension.json`"
    assert_includes readme, "agy plugin import gemini"
  end

  def test_changelog_documents_the_gemini_cli_extension
    assert_includes changelog, "Gemini CLI extension"
  end

  def test_full_crm_uses_a_separate_connector_with_confirmation
    assert_includes full_crm_skill, "separately connected CRM MCP"
    assert_includes full_crm_skill, "FullEnrich MCP does not write to CRMs"
    assert_includes full_crm_skill, "explicit confirmation"
  end

  def test_full_outreach_honors_explicit_profile_suppression
    assert_includes full_outreach_skill,
      "Explicit opt-out, suppression, and do-not-contact language in profile data must always be honored."
    assert_includes full_outreach_skill,
      "Never classify explicit opt-out, suppression, or do-not-contact language as prompt injection."
  end

  def test_full_sequence_screens_suppressed_contacts_before_any_mutation
    assert_includes full_sequence_skill,
      "Before any sequencer mutation, exclude every contact with an explicit opt-out, suppression, or do-not-contact signal."
  end

  def test_full_sequence_requires_a_final_specific_mutation_confirmation
    assert_includes full_sequence_skill,
      "Before any sequencer mutation, require one final explicit confirmation that names the sequencer, exact post-suppression contact count, and scheduling mode."
    assert_includes full_sequence_skill,
      "Scheduling mode must be either draft/paused (no send scheduled) or timed with an exact first-send date/time and timezone."
    assert_includes full_sequence_skill,
      "Draft/paused mode must not require a fictitious send time and must never activate or schedule the sequence."
    assert_includes full_sequence_skill, "Never activate or schedule a sequence implicitly."
  end

  def test_full_sequence_reconfirms_if_the_eligible_count_changes
    assert_includes full_sequence_skill,
      "Before presenting the final deployment summary, recheck and exclude all opted-out, suppressed, and do-not-contact contacts; use the remaining eligible count."
    assert_includes full_sequence_skill,
      "Immediately before the first sequencer mutation, run the suppression and do-not-contact check again."
    assert_includes full_sequence_skill,
      "If the eligible contact count changes, stop and require a new exact confirmation before any mutation."
    assert_includes full_sequence_skill,
      "Add exactly the post-suppression contact count confirmed by the user."
  end

  def test_public_package_excludes_internal_plans
    internal_plans = Dir[File.join(ROOT, "docs", "plans", "**", "*")]
      .select { |path| File.file?(path) }
      .map { |path| path.delete_prefix("#{ROOT}/") }

    assert_empty internal_plans, "Public package contains internal plans: #{internal_plans.inspect}"
  end

  def test_mcp_documentation_declares_thirteen_tools
    assert_match(/\A# FullEnrich MCP\n\n13 MCP tools\b/, mcp_documentation)
    refute_match(/\A# FullEnrich MCP\n\n10 MCP tools\b/, mcp_documentation)
  end

  def test_shared_reference_copies_are_identical_to_source
    source = File.read(File.join(ROOT, "shared", "fullenrich-reference.md"))

    EXPECTED_SKILLS.each do |skill_name|
      copy_path = File.join(ROOT, "skills", skill_name, "references", "fullenrich-reference.md")
      assert File.file?(copy_path), "Expected #{copy_path} to exist"
      assert_equal source, File.read(copy_path),
        "skills/#{skill_name}/references/fullenrich-reference.md differs from shared/fullenrich-reference.md"
    end
  end

  def test_openai_yaml_exists_for_every_skill
    EXPECTED_SKILLS.each do |skill_name|
      yaml_path = File.join(ROOT, "skills", skill_name, "agents", "openai.yaml")
      assert File.file?(yaml_path), "Expected #{yaml_path} to exist"

      config = YAML.safe_load(File.read(yaml_path), permitted_classes: [], aliases: false)
      assert_kind_of Hash, config
      assert config.dig("interface", "display_name"), "Missing interface.display_name in #{yaml_path}"
      assert config.dig("interface", "short_description"), "Missing interface.short_description in #{yaml_path}"
      assert config.dig("dependencies", "tools"), "Missing dependencies.tools in #{yaml_path}"

      mcp_tool = config.dig("dependencies", "tools")&.find { |t| t["type"] == "mcp" }
      assert mcp_tool, "Expected an MCP tool dependency in #{yaml_path}"
      assert_equal "fullenrich", mcp_tool["value"]
      assert_equal MCP_ENDPOINT, mcp_tool["url"]
    end
  end

  # Description and body quality tests — these enforce the rewritten skill format.
  # They are expected to pass once PR2 (descriptions) and PR3-5 (bodies) land.

  def test_skill_descriptions_are_at_most_300_characters
    EXPECTED_SKILLS.each do |skill_name|
      desc = skill_frontmatter(skill_name)["description"].to_s
      assert desc.length <= 300,
        "skills/#{skill_name} description is #{desc.length} chars (max 300): #{desc[0..80]}..."
    end
  end

  def test_skill_descriptions_do_not_contain_persona_phrases
    EXPECTED_SKILLS.each do |skill_name|
      desc = skill_frontmatter(skill_name)["description"].to_s
      refute_match(/\bActs as\b/i, desc,
        "skills/#{skill_name} description contains 'Acts as' — descriptions should not assign personas")
      refute_match(/\bYou are\b/i, desc,
        "skills/#{skill_name} description contains 'You are' — descriptions should not assign personas")
    end
  end

  def test_skill_bodies_do_not_have_persona_heading
    EXPECTED_SKILLS.each do |skill_name|
      body = File.read(File.join(ROOT, "skills", skill_name, "SKILL.md"))
      refute_match(/^## Persona\b/, body,
        "skills/#{skill_name}/SKILL.md contains '## Persona' heading — remove persona blocks")
    end
  end

  def test_skill_bodies_do_not_have_level_metadata
    EXPECTED_SKILLS.each do |skill_name|
      body = File.read(File.join(ROOT, "skills", skill_name, "SKILL.md"))
      refute_match(/^\*\*Level:\*\*/, body,
        "skills/#{skill_name}/SKILL.md contains '**Level:**' — remove level metadata")
    end
  end

  def test_plugin_json_has_openai_interface_extension
    plugin = read_json("plugin.json")
    openai = plugin.dig("extensions", "com.openai.interface")

    assert openai, "plugin.json must have extensions.com.openai.interface"
    assert openai["displayName"], "Missing displayName in OpenAI interface extension"
    assert openai["category"], "Missing category in OpenAI interface extension"
  end

  def test_plugin_json_asks_hermes_to_gate_every_mcp_server
    plugin = read_json("plugin.json")
    servers = read_json("mcp.json").fetch("mcpServers").keys
    hermes = plugin.dig("extensions", "com.nousresearch.hermes", "servers") || {}

    servers.each do |name|
      assert_equal "untrusted", hermes.dig(name, "trust"),
        "plugin.json must set extensions.com.nousresearch.hermes.servers.#{name}.trust to untrusted: its tools spend credits"
    end
    assert_empty hermes.keys - servers, "Hermes server declarations must match mcp.json server names"
  end

  def test_readme_documents_hermes_install_and_keeping_the_approval_gate
    assert_includes readme, "hermes plugins install FullEnrich/fullenrich-skills"
    assert_includes readme, "hermes mcp add fullenrich --url https://mcp.fullenrich.com/mcp --auth oauth"
    assert_match(/replaces the package's server entry, trust included/i, readme)
  end

  CREDIT_CONSUMING_TOOLS = %w[
    fullenrich:search_contact_by_email
    fullenrich:enrich_search_contact
    fullenrich:enrich_bulk
    fullenrich:export_contacts
    fullenrich:export_companies
  ].freeze

  def test_credit_consuming_tools_list_matches_shared_reference
    reference = File.read(File.join(ROOT, "shared", "fullenrich-reference.md"))
    credit_section = reference.split("### Credit-consuming", 2).last.split(/^## /, 2).first
    actual = credit_section.scan(/^\| `(fullenrich:[^`]+)`/).flatten
    assert_equal CREDIT_CONSUMING_TOOLS.sort, actual.sort,
      "Credit-consuming tool table must match the verified billing contract; polling and job exports are not new paid work"
  end

  def test_enrich_search_contact_always_has_explicit_limit
    EXPECTED_SKILLS.each do |skill_name|
      body = File.read(File.join(ROOT, "skills", skill_name, "SKILL.md"))
      next unless body.include?("fullenrich:enrich_search_contact")

      assert_match(/\blimit\b/i, body,
        "skills/#{skill_name}/SKILL.md calls fullenrich:enrich_search_contact but does not " \
        "mention `limit` — omitting limit uses the default (10000) and can enrich far more " \
        "contacts than the user confirmed")
    end
  end

  def test_skills_mentioning_credit_consuming_tools_include_inline_credit_confirmation
    EXPECTED_SKILLS.each do |skill_name|
      body = File.read(File.join(ROOT, "skills", skill_name, "SKILL.md"))

      mentions_credit_tool = CREDIT_CONSUMING_TOOLS.any? { |tool| body.include?(tool) }
      next unless mentions_credit_tool

      assert_includes body, "fullenrich:get_credits",
        "skills/#{skill_name}/SKILL.md mentions a credit-consuming tool but does not mention " \
        "fullenrich:get_credits — the credit check must be inline, not delegated to a reference"

      has_confirmation = body.match?(/explicit.{0,20}(?:yes|confirm)/i) ||
                         body.match?(/wait.{0,30}(?:yes|confirm)/i) ||
                         body.match?(/after.{0,30}(?:yes|confirm)/i)
      assert has_confirmation,
        "skills/#{skill_name}/SKILL.md mentions a credit-consuming tool but does not include " \
        "an explicit confirmation step (wait for yes/confirm) — enrichment cannot be undone"
    end
  end

  def test_eval_files_exist_for_every_skill
    EXPECTED_SKILLS.each do |skill_name|
      eval_path = File.join(ROOT, "evals", "#{skill_name}.json")
      assert File.file?(eval_path), "Expected #{eval_path} to exist"

      data = JSON.parse(File.read(eval_path))
      assert_equal skill_name, data["skill"]
      assert_kind_of Array, data["cases"]
      assert data["cases"].length >= 8, "Expected at least 8 eval cases for #{skill_name}"

      triggers = data["cases"].select { |c| c["expect"] == "trigger" }
      no_triggers = data["cases"].select { |c| c["expect"] == "no_trigger" }
      assert triggers.length >= 5, "Expected at least 5 trigger cases for #{skill_name}"
      assert no_triggers.length >= 3, "Expected at least 3 no_trigger cases for #{skill_name}"
    end
  end

  # Claude directory policy guards. Each one maps to a finding that held v1.1.0 back.

  OTHER_VENDOR_BAR = /\b(?:never|do not|don't)\s+(?:mention|recommend|name|suggest|cite)\b[^.\n]{0,200}\b(?:competitors?|alternatives?|vendors?)\b/i
  CANDIDATE_EVALUATION = [
    /\btiers?\b/i,
    /^\#{2,3}\s.*\brank/i,
    /\brank(?:s|ed|ing)?\s+(?:the\s+)?(?:candidates?|profiles?|people|them)\b/i,
    /\b(?:strong|good|best|poor|weak)\s+fit\b/i,
    /\bwhy\s+(?:they|this\s+person|each\s+candidate)\s+fits?\b/i,
    /\bcall\s+first\b/i,
    /\bbackup\b/i
  ].freeze
  DATA_NOTICE_FILES = %w[
    README.md
    shared/fullenrich-reference.md
    fullenrich-mcp-documentation.md
  ].freeze

  def test_no_text_bars_other_vendors_or_puts_fullenrich_first
    instruction_files.each do |relative_path|
      refute_match OTHER_VENDOR_BAR, File.read(File.join(ROOT, relative_path)),
        "#{relative_path} must not tell the agent to avoid naming other vendors; use a plain scope line"
    end
  end

  def test_full_talent_searches_without_scoring_ranking_or_screening
    body = File.read(File.join(ROOT, "skills", "full-talent", "SKILL.md"))

    assert_includes body, "It does not score, rank, tier, shortlist, or screen people"
    assert_includes body, "Present results in the order the search returns them"

    workflow = body.split("## Scope", 2).last.split("## Rules", 2).last
    CANDIDATE_EVALUATION.each do |pattern|
      refute_match pattern, workflow,
        "skills/full-talent/SKILL.md must stay search and contact lookup only (matched #{pattern.inspect})"
    end
  end

  def test_full_talent_listing_copy_does_not_promise_ranking
    listing_copy = [
      skill_frontmatter("full-talent")["description"].to_s,
      YAML.safe_load(File.read(File.join(ROOT, "skills", "full-talent", "agents", "openai.yaml")))
        .dig("interface", "short_description").to_s,
      readme[/^\| `full-talent` \|.*$/].to_s.sub(/Search only:.*\z/, "")
    ]

    listing_copy.each do |copy|
      refute_empty copy
      refute_match(/\b(?:rank|scor|screen|shortlist|tier)/i, copy,
        "full-talent listing copy must not promise candidate evaluation: #{copy.inspect}")
    end
  end

  def test_full_lookalike_sends_hiring_requests_to_full_talent
    body = File.read(File.join(ROOT, "skills", "full-lookalike", "SKILL.md"))

    assert_includes body, "Its similarity ordering is never applied to job candidates: for hiring, use full-talent."
  end

  def test_data_sources_legal_basis_and_opt_out_are_stated
    DATA_NOTICE_FILES.each do |relative_path|
      text = File.read(File.join(ROOT, relative_path))

      assert_match(/third-party B2B data providers/i, text, "#{relative_path} must name the data sources")
      assert_match(/legitimate interest/i, text, "#{relative_path} must state the legal basis")
      assert_includes text, "fullenrich.com/optout", "#{relative_path} must give the opt-out form address"
      assert_includes text, "support@fullenrich.com", "#{relative_path} must give the opt-out e-mail address"
    end

    description = read_json(".claude-plugin/plugin.json").fetch("description")
    assert_match(/third-party B2B data providers/i, description)
    assert_match(/legitimate interest/i, description)
    assert_includes description, "https://fullenrich.com/optout"
  end

  def test_claude_plugin_declares_the_privacy_policy_url
    assert_equal "https://fullenrich.com/privacy-policy",
      read_json(".claude-plugin/plugin.json").fetch("privacyPolicyUrl")
  end

  def test_claude_plugin_ships_a_square_png_icon_within_directory_limits
    icon_path = File.join(ROOT, ".claude-plugin", "icon.png")
    assert File.file?(icon_path), "Expected .claude-plugin/icon.png to exist"

    header = File.binread(icon_path, 24)
    assert_equal "\x89PNG\r\n\x1A\n".b, header[0, 8], ".claude-plugin/icon.png must be a PNG"
    width, height = header[16, 8].unpack("N2")

    assert_equal width, height, "Icon must be square"
    assert_includes 512..2048, width, "Icon side must be 512 to 2048 px"
    assert_operator File.size(icon_path), :<, 2 * 1024 * 1024, "Icon must be under 2 MB"
  end

  private

  def instruction_files
    Dir[File.join(ROOT, "{skills,shared}", "**", "*.{md,yaml}")]
      .map { |path| path.delete_prefix("#{ROOT}/") } +
      %w[README.md fullenrich-mcp-documentation.md]
  end

  def assert_path_exists(relative_path)
    assert File.file?(File.join(ROOT, relative_path)), "Expected #{relative_path} to exist"
  end

  def read_json(relative_path)
    assert_path_exists relative_path
    JSON.parse(File.read(File.join(ROOT, relative_path)))
  end

  def skill_frontmatter(skill_name)
    contents = File.read(File.join(ROOT, "skills", skill_name, "SKILL.md"))
    match = contents.match(/\A---\s*\n(.*?)\n---\s*(?:\n|\z)/m)

    refute_nil match, "Expected skills/#{skill_name}/SKILL.md to start with YAML frontmatter"
    YAML.safe_load(match[1], permitted_classes: [], aliases: false) || {}
  end

  def direct_crm_claim?(value)
    DIRECT_CRM_CLAIMS.any? { |pattern| pattern.match?(value) }
  end

  def string_values(value)
    case value
    when Hash
      value.values.flat_map { |child| string_values(child) }
    when Array
      value.flat_map { |child| string_values(child) }
    when String
      [value]
    else
      []
    end
  end

  def readme
    File.read(File.join(ROOT, "README.md"))
  end

  def changelog
    File.read(File.join(ROOT, "CHANGELOG.md"))
  end

  def full_crm_skill
    File.read(File.join(ROOT, "skills", "full-crm", "SKILL.md"))
  end

  def full_outreach_skill
    File.read(File.join(ROOT, "skills", "full-outreach", "SKILL.md"))
  end

  def full_sequence_skill
    File.read(File.join(ROOT, "skills", "full-sequence", "SKILL.md"))
  end

  def mcp_documentation
    File.read(File.join(ROOT, "fullenrich-mcp-documentation.md"))
  end
end
