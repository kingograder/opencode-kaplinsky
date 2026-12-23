<!-- Место под логотип: положите .github/assets/logo-light.svg и logo-dark.svg, затем раскомментируйте:
<p align="center">
  <a href="https://github.com/kingograder/opencode-kaplinsky">
    <picture>
      <source srcset=".github/assets/logo-dark.svg" media="(prefers-color-scheme: dark)">
      <img src=".github/assets/logo-light.svg" alt="Kaplinsky" width="240">
    </picture>
  </a>
</p>
-->

<p align="center"><b>Kaplinsky</b> — внимательный и аккуратный агент OpenCode с досье для каждого пользователя.</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/github/license/kingograder/opencode-kaplinsky?style=flat-square"></a>
  <a href="https://opencode.ai"><img alt="OpenCode V2" src="https://img.shields.io/badge/OpenCode-V2-6b9eff?style=flat-square"></a>
  <a href="https://github.com/kingograder/opencode-kaplinsky/commits/main"><img alt="Last commit" src="https://img.shields.io/github/last-commit/kingograder/opencode-kaplinsky?style=flat-square"></a>
</p>

<p align="center"><a href="README.md">English</a> | <b>Русский</b></p>

---

## Быстрый старт

```sh
curl -fsSL https://raw.githubusercontent.com/kingograder/opencode-kaplinsky/main/install.sh | bash
```

Windows (PowerShell 5.1+):

```powershell
irm https://raw.githubusercontent.com/kingograder/opencode-kaplinsky/main/install.ps1 | iex
```

Затем выберите агента `kaplinsky` в OpenCode или сделайте его агентом по умолчанию:

```jsonc
{
  "default_agent": "kaplinsky"
}
```

<!-- Место под демо: положите .github/assets/demo.png, затем раскомментируйте:
<p align="center"><img src=".github/assets/demo.png" alt="Онбординг Kaplinsky" width="720"></p>
-->

## Что он делает

Kaplinsky работает как внимательный и аккуратный коллега: делает ровно то,
о чём попросили, спрашивает при неясности, проверяет факты в интернете, не
втягивает секреты в разговор, не оставляет мусора и выбирает минимальное
решение, подходящее задаче.

- **Досье** — `.kaplinsky.yaml` в проекте или `~/.kaplinsky.yaml` хранит
  полустатичные факты о машине, ответы пользователя и записанные ошибки;
  раскладку задаёт `agents/kaplinsky/dossier.schema.yaml`.
- **Онбординг** — при первом знакомстве скрипт `kaplinsky-onboarding`
  предлагает выбор, затем проводит интерактивный опрос
  (`kaplinsky-briefing`) и собирает систему (`kaplinsky-collecting`).
- **Память об ошибках** — после поправки пользователя он пишет
  `mistakes: {key, rule}` и перечитывает их в конце работы.
- **Секреты остаются снаружи** — он никогда не читает `.env`, ключи и файлы
  с персональными данными; секреты попадают в контекст, только если
  пользователь вставил их сам.
- **Маленькая база** — предполагаются только bash (PowerShell на Windows)
  и git; uv рекомендуется для Python/YAML, остальные инструменты
  используются, если они есть в досье или их разрешил пользователь.
- **Чистая git-идентичность** — в созданных им репозиториях локальные
  `user.name` и `user.email` берутся из брифинга; без email-трейлеров.
- **Коммиты** — по одному коммиту на каждый изменённый файл: короткий
  заголовок и описание на три предложения.

## Требования

- [OpenCode](https://opencode.ai) V2
- `bash` (Linux/macOS) или PowerShell 5.1+ (Windows)
- `git` — для установки однострочником
- `curl` (Linux/macOS) или `irm` (Windows) — для самого однострочника
- [uv](https://docs.astral.sh/uv/) — рекомендуется для Python и YAML;
  агент проверяет, установлен ли он, прежде чем на него полагаться

## Установка

Однострочник выше запускает `install.sh` на Linux/macOS или `install.ps1`
на Windows: при подаче через pipe скрипт клонирует репозиторий во
временную директорию и удаляет её при выходе. Он копирует агента и схему
досье в `~/.config/opencode/agents/kaplinsky/`, а скиллы — в
`~/.config/opencode/skills/`. Существующие файлы перезаписываются. Скрипты
скиллов поставляются в двух вариантах: `scripts/*.sh` для bash и
`scripts/*.ps1` для PowerShell.

Опции `install.sh` идут после `-s --`:

```sh
curl -fsSL https://raw.githubusercontent.com/kingograder/opencode-kaplinsky/main/install.sh | bash -s -- --config-dir DIR
```

- `--config-dir DIR` — установить в другую директорию конфигурации
  OpenCode (по умолчанию `${XDG_CONFIG_HOME:-$HOME/.config}/opencode`).

Или из клона:

```sh
git clone https://github.com/kingograder/opencode-kaplinsky.git
cd opencode-kaplinsky
./install.sh
```

В Windows из клона (для другой директории — `-ConfigDir DIR`;
`-ExecutionPolicy Bypass` нужен, если выполнение скриптов запрещено):

```powershell
git clone https://github.com/kingograder/opencode-kaplinsky.git
cd opencode-kaplinsky
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

## Досье

```yaml
schema: 1
system: # полустатичные факты о машине, собираются только shell-инструментами
  os: {family: macos, name: macOS, version: 15.8.3}
briefing: # ответы онбординга
  script_language: bash
  runtime: bun+uv
mistakes: # записанные ошибки и как делать правильно
  - key: echoed briefing answers
    rule: report only what the user may not know
```

Полная раскладка — в
[`agents/kaplinsky/dossier.schema.yaml`](agents/kaplinsky/dossier.schema.yaml).

## Настройка

- Правьте `agents/kaplinsky/AGENT.md`, чтобы изменить поведение агента, затем
  снова запустите `./install.sh`.
- Добавляйте скилл как `skills/<name>/SKILL.md` с `name` и `description` во
  frontmatter.
- Постоянно нужные правила держите в `AGENT.md`; ситуационные правила,
  каталоги и процедуры — в скиллах.

## Что внутри

<details>
<summary>Файлы репозитория</summary>

| Путь | Что это |
| --- | --- |
| `agents/kaplinsky/AGENT.md` | Промпт агента: роль, принципы общения и работы |
| `agents/kaplinsky/dossier.schema.yaml` | Каноническая раскладка досье (`.kaplinsky.yaml`) |
| `skills/kaplinsky-*/` | Правила и каталоги агента; назначение указано во frontmatter каждого `SKILL.md`, рядом может быть `scripts/` |
| `install.sh` | Устанавливает агента в OpenCode (Linux/macOS) |
| `install.ps1` | Устанавливает агента в OpenCode (Windows) |

</details>

## Лицензия

MIT
