---
name: full-signups
description: "Finds the business profile (name, title, company) behind personal-email signups, such as Gmail addresses from event registrations or a product signup page, with FullEnrich reverse email lookup. Adds work emails and a follow-up draft on request. Not for lists that already have names (full-csv)."
---

# Full Signups

See [references/fullenrich-reference.md](references/fullenrich-reference.md) for MCP tool names, response schema, statuses, and business rules.

## Rules

- Work only on people who signed up with the user: event registrations, trial or product signups, waitlists. The follow-up is legitimate because they gave the user that address. Decline scraped or purchased email lists.
- A row is a match only when the lookup returns a profile for that exact email. Never infer a person from the address itself (`j.doe84@`) or from the name typed in a form, and never fill a gap from memory or web search. An unmatched row stays "No profile found".
- Two paid steps, two separate confirmations: the reverse lookup, then work emails. A yes to the first does not cover the second.
- Deduplicate before spending credits.
- Exclude every row with an opt-out, unsubscribe, or do-not-contact signal before any lookup, and keep it out of the drafts.
- Draft only. Never send a message; the user reviews and sends.

## Workflow

### 1. Identify the source and preview the list

The source decides the follow-up angle and names the output list. Ask if it is not stated:

- **Event**: event name and date, and whether the file separates registered from checked-in.
- **Product signup**: what they signed up for (trial, free plan, waitlist) and when.

If one file mixes sources, split it and produce one list per source.

Read the file or pasted list. Detect the email column and any context columns (name as typed, registration date, check-in status, ticket type, plan, form answers). Lowercase and trim emails, then remove exact duplicates.

Show the first 5 rows and state: "[X] rows, [Y] unique emails: [A] personal addresses (gmail.com, outlook.com, yahoo.com, icloud.com, proton.me...), [B] work-domain addresses, [C] invalid or excluded." The lookup also accepts work emails; ask whether to include them or keep to personal addresses.

### 2. Check credits and confirm the lookup

Call `fullenrich:get_credits`. A reverse lookup costs 1 credit per profile found and nothing when no profile is found, so the maximum is 1 credit per unique email. Show the email count, the maximum cost, and the balance, then wait for explicit "yes".

On a long list, offer a first pass on the rows that matter most to the user (checked-in attendees, the latest signups). The user chooses the scope.

### 3. Run the reverse lookup

Call `fullenrich:search_contact_by_email` with `emails` as a JSON array (not a string) and a descriptive `name` label, for example "Spring meetup registrations - reverse lookup". Max 100 emails per call; batch larger lists.

The job is asynchronous. Poll `fullenrich:get_enrichment_results` every ~20 seconds. It returns at most 10 rows: for 10 emails or fewer, read the rows there. For more, call `fullenrich:export_enrichment_results` (format: csv), give the user the download link, and ask them to share the file back to continue.

### 4. Present who is behind each address

One table per source, one row per signup email: Signup email, Name, Title, Company, Location, LinkedIn, Status. Use only fields the lookup returned and leave missing cells empty.

- **Match**: a profile came back for this email.
- **No profile found**: say "No profile found. No credit used." and list these rows apart. They stay in the user's normal signup follow-up.
- **Same person**: when several addresses return the same LinkedIn profile, merge them into one contact, keep every signup email on it, and count the person once.
- **Check**: when the returned name contradicts the name typed in the form, show both and let the user decide. Shared and family mailboxes do this.

Summarize in one line: "[Y] addresses, [M] profiles found, [P] distinct people, [N] not found."

### 5. Pick who to reach out to

Ask the user's criteria (titles, seniority, company size, industry) or let them pick rows. For each contact kept, state the profile fact that meets the criterion. Do not invent fit: a contact with a thin profile is listed as "not enough data to qualify".

Deliver the list per source: contacts to reach out to, contacts set aside, addresses not found.

### 6. Find work emails (on request)

Only when the user asks. Call `fullenrich:get_credits` again. Estimate ~1 credit per work email found (phones ~10 each, only if requested). Show the selected contacts, the estimate, and the balance, then wait for explicit "yes".

Call `fullenrich:enrich_bulk` with `contacts` as a JSON array built from the matched profiles (`linkedin_url`, `firstname`, `lastname`, `company` or `domain`), `fields: ["contact.work_emails"]`, and a `name` label. Poll `fullenrich:get_enrichment_results`.

Use DELIVERABLE and PROBABLY_VALID emails. Flag CATCH_ALL. Do not use INVALID. If no work email is found, say so; the signup address is still the one the person gave.

### 7. Draft the follow-up

Write to the person as someone who signed up, not as a cold prospect. Use their role only where it makes the message more useful to them.

- **Event**: name the event. Checked in: thank them and continue the conversation. Registered but absent: offer what they missed. One next step.
- **Product signup**: name what they signed up for. Offer help reaching the outcome their role likely wants from it. One next step.

Keep it short: a subject under 7 words, 3 to 5 sentences, one CTA. Mirror the user's voice if they give an example. Ask which address to write to: the signup address the person gave, or the work email found.

If a CRM MCP is separately connected, check (read only) whether the contact or company already has an owner, and say so before drafting. If a mail connector is connected and the user agrees, save the message as a draft. Nothing is sent.

## Gotchas

- `emails` and `contacts` must be JSON arrays, not strings.
- A match is charged even when the person turns out to be irrelevant. That is why step 2 offers a first pass.
- Profile data can lag a job change. Present titles as "current role per FullEnrich", not as confirmed fact.
- CREDITS_INSUFFICIENT on a work email means no data found for that contact, not a balance problem.
