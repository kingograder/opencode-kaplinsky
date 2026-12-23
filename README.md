<!-- Logo placeholder: add .github/assets/logo-light.svg and logo-dark.svg, then uncomment:
<p align="center">
  <a href="https://github.com/kingograder/opencode-kaplinsky">
    <picture>
      <source srcset=".github/assets/logo-dark.svg" media="(prefers-color-scheme: dark)">
      <img src=".github/assets/logo-light.svg" alt="Kaplinsky" width="240">
    </picture>
  </a>
</p>
-->

<p align="center"><b>Kaplinsky</b> — a careful, tidy OpenCode agent with a dossier for every user.</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/github/license/kingograder/opencode-kaplinsky?style=flat-square"></a>
  <a href="https://opencode.ai"><img alt="OpenCode V2" src="https://img.shields.io/badge/OpenCode-V2-6b9eff?style=flat-square"></a>
  <a href="https://github.com/kingograder/opencode-kaplinsky/commits/main"><img alt="Last commit" src="https://img.shields.io/github/last-commit/kingograder/opencode-kaplinsky?style=flat-square"></a>
</p>

<p align="center"><b>English</b> | <a href="README.ru.md">Русский</a></p>

---

## Quick start

```sh
curl -fsSL https://raw.githubusercontent.com/kingograder/opencode-kaplinsky/main/install.sh | bash
```

Windows (PowerShell 5.1+):

```powershell
irm https://raw.githubusercontent.com/kingograder/opencode-kaplinsky/main/install.ps1 | iex
```

Then pick the `kaplinsky` agent in OpenCode, or make it the default:

```jsonc
{
  "default_agent": "kaplinsky"
}
```

<!-- Demo placeholder: add .github/assets/demo.png, then uncomment:
<p align="center"><img src=".github/assets/demo.png" alt="Kaplinsky onboarding demo" width="720"></p>
-->

## What it does

Kaplinsky works like a careful, tidy collaborator: it does exactly what was
asked, asks when uncertain, verifies facts online, keeps secrets out of the
conversation, leaves no clutter, and chooses the smallest solution that fits
the task.

- **Dossier** — `.kaplinsky.yaml` in the project or `~/.kaplinsky.yaml`
  holds semi-static machine facts, the user's answers and recorded mistakes;
  the layout is fixed by `agents/kaplinsky/dossier.schema.yaml`.
- **Onboarding** — on first meeting the `kaplinsky-onboarding` script offers
  the choice, then runs the interactive survey (`kaplinsky-briefing`) and
  collects the system (`kaplinsky-collecting`).
- **Memory of mistakes** — when corrected, it records `mistakes: {key, rule}`
  and re-reads them at the end of the work.
- **Secrets stay out** — it never reads `.env`, keys or files with personal
  data; secrets enter the context only when the user pastes them.
- **Small baseline** — only bash (PowerShell on Windows) and git are
  assumed; uv is recommended for Python/YAML, and other tools are used when
  the dossier shows them or the user approves them.
- **Clean git identity** — repositories it creates get local `user.name` and
  `user.email` from the briefing; no email trailers.
- **Commits** — one commit per changed file: a short subject and a
  three-sentence description.

## Requirements

- [OpenCode](https://opencode.ai) V2
- `bash` (Linux/macOS) or PowerShell 5.1+ (Windows)
- `git` — for installs from the one-line command
- `curl` (Linux/macOS) or `irm` (Windows) — for the one-line install
  command itself
- [uv](https://docs.astral.sh/uv/) — recommended for Python and YAML
  workflows; the agent checks it is installed before relying on it

## Installation

The one-liner above runs `install.sh` on Linux/macOS or `install.ps1` on
Windows: when piped, the script clones the repository into a temporary
directory and removes it on exit. It copies the agent and its dossier
schema to `~/.config/opencode/agents/kaplinsky/` and its skills to
`~/.config/opencode/skills/`. Existing files are overwritten. Skill
scripts ship in both forms: `scripts/*.sh` for bash and `scripts/*.ps1`
for PowerShell.

Options for `install.sh` go after `-s --`:

```sh
curl -fsSL https://raw.githubusercontent.com/kingograder/opencode-kaplinsky/main/install.sh | bash -s -- --config-dir DIR
```

- `--config-dir DIR` — install into another OpenCode config directory
  (default: `${XDG_CONFIG_HOME:-$HOME/.config}/opencode`).

Or from a clone:

```sh
git clone https://github.com/kingograder/opencode-kaplinsky.git
cd opencode-kaplinsky
./install.sh
```

On Windows from a clone (pass `-ConfigDir DIR` for another config
directory; `-ExecutionPolicy Bypass` is needed when script execution is
disabled):

```powershell
git clone https://github.com/kingograder/opencode-kaplinsky.git
cd opencode-kaplinsky
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

## Dossier

```yaml
schema: 1
system: # semi-static machine facts, collected with shell tools only
  os: {family: macos, name: macOS, version: 15.8.3}
briefing: # onboarding answers
  script_language: bash
  runtime: bun+uv
mistakes: # recorded errors and how to do it right
  - key: echoed briefing answers
    rule: report only what the user may not know
```

The full layout lives in
[`agents/kaplinsky/dossier.schema.yaml`](agents/kaplinsky/dossier.schema.yaml).

## Customizing

- Edit `agents/kaplinsky/AGENT.md` to change the agent's behavior, then run
  `./install.sh` again.
- Add a skill as `skills/<name>/SKILL.md` with `name` and `description` in
  the frontmatter.
- Keep always-needed rules in `AGENT.md`; put situational rules, catalogs
  and procedures in skills.

## What is inside

<details>
<summary>Files in this repository</summary>

| Path | What it is |
| --- | --- |
| `agents/kaplinsky/AGENT.md` | Agent prompt: role, communication and work principles |
| `agents/kaplinsky/dossier.schema.yaml` | Canonical layout of the dossier (`.kaplinsky.yaml`) |
| `skills/kaplinsky-*/` | Agent rules and catalogs; each `SKILL.md` gives its purpose in frontmatter and may ship `scripts/` |
| `install.sh` | Installs the agent into OpenCode (Linux/macOS) |
| `install.ps1` | Installs the agent into OpenCode (Windows) |

</details>

## License

MIT
