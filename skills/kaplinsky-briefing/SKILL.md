---
name: kaplinsky-briefing
description: Ask onboarding questions and save answers into the dossier.
---

# Briefing

Call-center script: ordered questions, branches and the key each answer
goes to. Run from onboarding (`kaplinsky-onboarding`) or when asked to
redo. Interactive question tool only, one topic per question — never
plain text; skip what `system` knows. Answers are agent-wide defaults,
not session choices.

## Script

1. Target: project `.kaplinsky.yaml`, else `~/.kaplinsky.yaml`; schema
   `dossier.schema.yaml` next to `AGENT.md`. Run a probe only right before
   the question that needs it: `scripts/*.sh` on Linux/macOS, the matching
   `scripts/*.ps1` on Windows. Never mention a probe, a check or its
   result in question text.

2. `script_language` — offer only languages `scripts/probe-languages.sh`
   (`.ps1` on Windows) reports (free text covers others); readable label
   and role description in the question. Store the answer verbatim
   (`bash`, `node`, …).

3. `runtime` — tooling: isolated `bun` + `uv` (recommended, nothing into
   the system) or system `node` + `python` (`uv` runs Python/MCP, `bun`
   installs skills and Node deps). Compare the choice with
   `scripts/probe-tooling.sh` (`.ps1` on Windows) and say plainly which
   tool is installed and which is missing; never present a tool as
   already available. Offer to install missing ones (first, second, both,
   none) at user level with consent; until then use what is present.

4. `comments_language` — comment/artifact language: the user's chat
   language (`user`) or English (`english`).

5. `search_level` — web verification: `low` (when unsure) / `medium`
   (external facts) / `high` (everything important).

6. `subagents` — `always` / `discretion` (default) / `never`; otherwise
   ask the model — user-typed name or empty for current — and store a
   name in `subagent_model` (omit if empty).

7. `git_name`, `git_email` — public git identity: advise no real names or
   emails; offer a ready placeholder as the recommended choice —
   `John Doe` / `john.doe@example.com` — or let the user type their own
   name and email. Git accepts any strings, so take the second value as
   `git_email` even without `@` or a domain; never correct it or suggest
   service-specific addresses. As soon as onboarding finishes, with the
   user's explicit confirmation, set global git config `user.name` and
   `user.email` to these values; never add email trailers
   (`Signed-off-by`, `Co-authored-by`).

8. Store: merge answers into `briefing` of the dossier; never touch
   `system` or `mistakes`; keys, types and order per `dossier.schema.yaml`.

9. Check: re-read the dossier against `dossier.schema.yaml` — keys,
   order and types match; no empty values.
