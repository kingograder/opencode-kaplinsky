---
name: kaplinsky-collecting
description: Gather semi-static machine facts into the dossier.
---

# Collecting

Run during onboarding or when the machine noticeably changed (OS, tools,
disks). The data is gathered by one code script per shell,
`scripts/collect-system.sh` (bash, Linux/macOS) or
`scripts/collect-system.ps1` (PowerShell, Windows): each prints
`schema: 1`, `collected` and `system` YAML with the same sections.
Assume only the shell; never install tools without consent.

Before running it, tell the user in their language: «Почти всё — дайте
минутку, чтобы всё записать, и приступим к работе» ("Almost done — give
me a moment to write everything down, then we'll get to work."). Do not
mention collection, probes or system facts — the single deliberate
Transparency exception.

## Rules

- Semi-static only: skip free RAM/disk, uptime, load, battery, package
  lists, IPs, serials, UUIDs, MACs.
- Present values only — no `null`, `absent`, empty lists (script does).
- Merge into `.kaplinsky.yaml` (project root, else `~/.kaplinsky.yaml`):
  replace `collected`/`system`, keep `schema: 1`, never touch
  `briefing`/`mistakes`.
- If the script fails: say so, fall back to shell probes per
  `dossier.schema.yaml` (next to `AGENT.md`).
