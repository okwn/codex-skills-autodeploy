# Codex Auto-Deploy Skill

## Purpose

Provides deterministic, stepwise deployment guidance for Codex CLI and coding agents. Every deployment follows a strict inspect → detect → manifest → execute → verify sequence.

## Activation Triggers

```
deploy <project>
deploy to coolify
deploy to dokploy
setup ci/cd
deploy compose stack
help me deploy
```

## Skill Files

| File | Role |
|------|------|
| `SKILL.md` | This file - overview and activation |
| `OPERATING_RULES.md` | Mandatory rules the agent must follow |
| `COMMAND_PATTERNS.md` | Reproducible command templates for every detection task |
| `EXAMPLES.md` | Complete end-to-end deployment examples |
| `templates/` | Machine-readable manifest templates |

## Core Sequence

```
[1] INSPECT    → Read project files, classify type
[2] DETECT     → Infer runtime, build, port, secrets
[3] MANIFEST   → Write deploy.intent.yaml
[4] SELECT     → Choose MCP target (coolify/dokploy)
[5] READ-ONLY  → Run verification checks (no mutations)
[6] MUTATE     → Create app, set envs, assign domain, deploy
[7] VERIFY     → Poll status, check health, analyze logs
```

## Project Type Classification

```
COMPOSE    → docker-compose.yml exists → kind: ComposeApp
DOCKERFILE → Dockerfile exists         → kind: DockerfileApp
STATIC     → dist/|build/|_site/      → kind: StaticSite
SOURCE     → package.json             → kind: SourceApp
PYTHON     → requirements.txt         → kind: SourceApp (Python)
GO         → go.mod                   → kind: SourceApp (Go)
PHP        → composer.json            → kind: DockerfileApp (PHP)
```

## Platform Selection

| Condition | Platform |
|-----------|----------|
| Docker-in-Docker needed | `dokploy` |
| Managed databases needed | `dokploy` |
| GitLab source | `dokploy` |
| ZIP upload source | `dokploy` |
| Low memory (<512MB) | `coolify` |
| Static site | `coolify` |
| Simple Node.js | `coolify` |
| Simple Python | `coolify` |

## Guardrails (see OPERATING_RULES.md)

- No secret values in manifests — use `${PLACEHOLDER}` only
- No `.env` file reading — only `.env.example`
- No mutations without explicit human approval
- No public exposure unless `visibility: public` in manifest
- No guessing — always derive from files or ask

## Output Format

All agent output follows this structure:

```
## [PHASE] <Action>

**Status:** <pending|in-progress|success|failure>

**Files Read:**
- <file path>

**Detection:**
- <key>: <value>

**Next Action:** <what happens next>
```
