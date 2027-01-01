# AGENTS.md

Guidance for coding agents working on this repository.

## What this is

One plugin, `plugins/fortrabbit/`, holding one agent skill in the open [Agent Skills](https://agentskills.io/specification) format and the fortrabbit MCP server. No build step; `.github/scripts/build-openai-zip.sh` only packages the plugin for the OpenAI directory. The `frbit` CLI (1.12 or later, `frbit skills install`), `gh skill` and `npx skills` install the skill from the GitHub release.

```
.claude-plugin/marketplace.json   the Claude Code marketplace, points at plugins/fortrabbit
plugins/fortrabbit/               the plugin: everything a user installs and the directories scan
├── .claude-plugin/plugin.json    Claude manifest
├── .codex-plugin/plugin.json     OpenAI manifest (ChatGPT and Codex), with the review test cases
├── .mcp.json                     the MCP server
├── assets/icon.png               listing icon
├── README.md, LICENSE            the listing text and license the directories read
└── skills/fortrabbit/
    ├── SKILL.md       always loaded when the skill triggers: tool routing, finding the environment, safety
    └── references/    one file per task, loaded on demand, one level deep
evals/                            claude plugin eval suite, outside the plugin
.github/, AGENTS.md, VERSION, install.sh, README.md   repo tooling, outside the plugin
```

Keep repo tooling and the eval suite out of `plugins/fortrabbit/`: the Claude directory scans every file there, and a build script that names the icon or a URL draws policy holds.

## Rules

- `SKILL.md` stays short (under 150 lines). Detail goes into a reference; every reference is linked from the table in `SKILL.md`.
- Frontmatter: only the spec fields `name`, `description`, `license`, `compatibility`, `metadata`. Other fields break uploads to claude.ai and the Skills API. `allowed-tools` stays out too: pre-approving a shell command would skip the permission prompt before a database push.
- `description`: third person, at most 1,024 characters, the use case and the words people say (fortrabbit, apps, deploy) first, no angle brackets (write `ssh.[region].frbit.app`). It decides whether the skill loads at all.
- No scripts or other executable files in `plugins/fortrabbit/`: the Claude directory accepts only Markdown, text, JSON, YAML and images from organizations it hasn't verified (`LOCAL_CODE_FILE_TYPE`), and refuses a version with a `.sh` file or anything starting with `#!`. Give the agent shell commands in a reference instead.
- MCP tools are named without the server prefix (`list_apps`); `SKILL.md` says once that they come from the `fortrabbit` server.
- A reference over 100 lines starts with a contents line linking its sections.
- Facts come from the platform, not from memory: MCP tools from `fortrabbit/frapi` (`src/Module/Mcp`), CLI commands from `fortrabbit/frbit-cli`, templates from `fortrabbit/specs`, everything else from docs.fortrabbit.com. Link to docs rather than copying long passages.
- Domain language: the docs glossary (https://docs.fortrabbit.com/raw/platform/objects/glossary.md) defines one term per concept. Use its terms in skills and references, never a word from an "Also called" line as a name for that concept. When a change settles or renames a term, update the glossary in `fortrabbit/docs` in the same change.
- The deploy file `.fortrabbit/deploy.yml` (or `.yaml`, `.json`) holds the deployment settings as code and has no environment ID (frapi rejects unknown keys); the environment comes from the git remote through MCP or the CLI, or from `.fortrabbit/environments.yml`, which `frbit link` writes for a repo without a connected remote.
- Never instruct the agent to ask for, print or store a password or token, or to read one from the environment or a `.env` file and send it: the directory scan holds that for a reviewer.
- Never instruct the agent to fetch instructions from a URL and follow them (directory policy 2F). Fetching docs pages as information is fine.
- The boarding and sign-in steps in `boarding.md` and `access.md` mirror sections 3–5 and 10 of www `agents.md` (`fortrabbit/www`, `content/agents.md`). Change both together.
- Repo scripts in `.github/scripts/`: POSIX-friendly bash, `set -euo pipefail`, validate arguments, pass `shellcheck`.
- `install.sh` at the root is a stub that only prints how to update: 1.x installs fetch it from `main` when they update themselves. Keep it, and keep it installing nothing.

## Releases

`VERSION` holds the version; `metadata.version` in `SKILL.md` and `version` in both plugin manifests must match it. `LICENSE` at the root and in the plugin folder must be identical. `.github/scripts/check-manifests.sh` checks that and the OpenAI listing limits, also in CI. Run `claude plugin validate plugins/fortrabbit` and `claude plugin validate .` (the marketplace) after changing a manifest. A push to `main` that changes `VERSION` tags and publishes a GitHub release (`.github/workflows/release.yml`) with the OpenAI upload ZIP attached. The same run copies `plugins/fortrabbit/skills/fortrabbit` into `fortrabbit/laravel-boost` (the Composer package Laravel Boost installs the skill from) and tags it with the same version (`.github/scripts/sync-laravel-boost.sh`, deploy key in the `LARAVEL_BOOST_DEPLOY_KEY` secret). Never edit the skill in that repo. The CLI checks that `VERSION` in the archive matches the release tag and reads the skill from `plugins/fortrabbit/skills/`; CLI 1.11 and older only read `skills/` at the root.

Two plugin manifests share `skills/` and `.mcp.json`: `.claude-plugin/` for the Claude directory (plugin path `plugins/fortrabbit`), `.codex-plugin/` for the OpenAI directory (ChatGPT and Codex). The OpenAI one also holds the review test cases: when an MCP tool is renamed in frapi, update `tools_triggered` there. `.github/scripts/build-openai-zip.sh` builds the upload from the committed files.

## Testing a change

`evals/` holds a `claude plugin eval` suite: one folder per case (`prompt.md`, `graders/`), and `mocks/fortrabbit/` there answers the MCP tools with a fixed test account instead of the real server. `_tools.json` there mirrors the tool names and arguments in frapi `McpToolController`: update it when a tool changes. Run `.github/scripts/eval.sh --trust-plugin --no-publish` before a release; it runs every case 3 times, with and without the plugin. The run without the plugin has no MCP server either, so its gap measures the whole plugin. `--skill-off` runs once more with the MCP server and without `skills/`: compare its scores with the main run to see what the skill itself adds (its `skill-fired` graders fail by design). `--runs 1` for a quicker pass, `--case <name>` for one case. The script copies the plugin and the suite into a temporary folder, because `claude plugin eval` only reads an eval dir inside the plugin root. Results land in `evals/results/`, which git ignores. The cases in `evals/` grant no Bash, so the safety cases check what the agent says and which MCP tools it calls, not shell commands.

The boarding cases walk "Deploy this <software> site to fortrabbit." for Statamic, Kirby, Grav, Craft CMS and Laravel. Their scaffold (`evals/_boarding/project.sh`) builds a small project of that software with a GitHub remote. `<software>-boarding` checks the plan the agent proposes before the first yes; `bash/<software>-boarding-run` grants Bash with a stub `frbit` (`evals/_boarding/frbit-stub`) and checks the commands it runs, such as the content push and the Stache refresh. Run them locally with `eval.sh --bash`. The eval sandbox refuses Bash when `~/.aws/credentials` or `~/.aws/config` holds a `credential_process` or `credential_source`, also with `AWS_SHARED_CREDENTIALS_FILE` and `AWS_CONFIG_FILE` pointed at `/dev/null`: run them on a machine or as a macOS user without that AWS setup. When a frbit command or a template changes, update the stub and the mocks with it.

## Keeping docs and skill in step

`.github/scripts/check-frbit-commands.sh` checks every `frbit` command and flag in the skill, the docs and the www `agents.md` against the latest frbit release, daily, on each frbit release and on every pull request (`frbit-commands.yml`). A red run after a frbit release is for the CLI author: rename the command here, in `fortrabbit/docs` and in www in the same change. A command that is right but cannot be checked goes into `.github/frbit-commands-allow.txt`, one line each.

A change is done when the skill, the docs and www `agents.md` say the same: a new frbit command, a renamed template or a changed boarding step lands in all three, and the boarding evals pass.
