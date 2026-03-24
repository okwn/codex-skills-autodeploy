# codex-skill-autodeploy

**Codex CLI deployment skill** — provides deterministic, stepwise deployment guidance for Codex and coding agents.

## Purpose

This skill provides Codex with a strict, repeatable deployment workflow. Every deployment follows the same 7-phase sequence: INSPECT → DETECT → MANIFEST → SELECT → READ-ONLY → MUTATE → VERIFY. Output is structured and reproducible, making agent behavior predictable and auditable.

## Why It Exists

Codex and similar coding agents need deployment capabilities, but ad-hoc deployments are error-prone. This skill:

- Provides **deterministic** deployment steps — same input always produces same workflow
- Enforces **operating rules** — violations are logged and reported, not silently fixed
- Separates **read-only** operations (safe) from **mutating** operations (require approval)
- Produces **structured output** — every phase has consistent log format
- Documents **failure playbooks** — common failures have documented fixes

## Key Features

- **7-phase deterministic workflow** — inspect → detect → manifest → select → read-only → mutate → verify
- **17 command patterns** — reproducible templates for every detection and deployment task
- **10 operating rules** — mandatory rules with violation handling
- **4 failure playbooks** — common deployment failures with diagnosis and recovery
- **Deploy intent manifest** — portable `deploy.intent.yaml` format
- **Read/write separation** — read-only tools safe for exploration; mutating tools require approval
- **Structured output** — every phase logged with consistent format

## Architecture Summary

```
┌─────────────────────────────────────────────────────────────┐
│  CODEX CLI                                                  │
│  ┌───────────────────────────────────────────────────────┐  │
│  │  codex-skill-autodeploy                                │  │
│  │                                                        │  │
│  │  PHASE 1: INSPECT   → Read project files                │  │
│  │  PHASE 2: DETECT   → Classify type, infer runtime      │  │
│  │  PHASE 3: MANIFEST → Write deploy.intent.yaml          │  │
│  │  PHASE 4: SELECT   → Choose coolify or dokploy          │  │
│  │  PHASE 5: READ-ONLY → Verify project, check name        │  │
│  │  PHASE 6: MUTATE   → Create, set envs, deploy          │  │
│  │  PHASE 7: VERIFY   → Poll status, check health         │  │
│  └───────────────────────────────────────────────────────┘  │
│                            │                                 │
│                            ▼                                 │
│  ┌──────────────┐   ┌──────────────────┐   ┌────────────┐  │
│  │ coolify-mcp  │   │  deploy.intent    │   │dokploy-mcp │  │
│  │              │◄──│    .yaml         │──►│            │  │
│  └──────────────┘   └──────────────────┘   └────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

### Skill Components

| Component | Location | Purpose |
|-----------|----------|---------|
| SKILL.md | `skill/` | Overview, activation, classification |
| OPERATING_RULES.md | `skill/` | OR-1 through OR-10 (mandatory rules) |
| COMMAND_PATTERNS.md | `skill/` | CP-1 through CP-17 (reproducible commands) |
| EXAMPLES.md | `skill/` | 7 complete examples with structured output |
| Templates | `templates/` | Machine-readable manifest templates |

## Supported Deployment Types

| Kind | Build Strategy | Platform |
|------|---------------|----------|
| `SourceApp` | Nixpacks | Coolify |
| `DockerfileApp` | Dockerfile | Either |
| `ComposeApp` | Docker Compose | Dokploy (prod), Coolify (dev) |
| `StaticSite` | Nixpacks | Coolify |

## Project Structure

```
codex-skill-autodeploy/
├── skill/
│   ├── SKILL.md                   # Overview and activation
│   ├── OPERATING_RULES.md          # OR-1 through OR-10
│   ├── COMMAND_PATTERNS.md         # CP-1 through CP-17
│   └── EXAMPLES.md                # 7 complete examples
├── templates/
│   ├── source-app.yaml           # Node/Python/Go source app template
│   ├── static-site.yaml         # Static site template
│   ├── dockerfile-app.yaml      # Custom Dockerfile template
│   ├── compose-app.yaml         # Docker Compose template
│   └── monorepo-app.yaml        # Monorepo sub-package template
├── docs/
│   ├── architecture.md
│   ├── decision-tree.md          # Platform selection guide
│   ├── failure-recovery.md       # Troubleshooting guide
│   └── manifest-spec.md          # deploy.intent.yaml spec
├── examples/                      # Additional examples
├── tests/                        # Unit tests
├── package.json
└── README.md
```

## Installation

### Codex Setup

Reference the skill in your Codex configuration:

```json
{
  "skills": ["codex-skill-autodeploy"]
}
```

Or reference the skill directory:

```json
{
  "skills": [
    {
      "name": "autodeploy",
      "path": "./codex-skill-autodeploy/skill"
    }
  ]
}
```

## Usage

### Activation Commands

```
deploy <project>
deploy to coolify
deploy to dokploy
deploy compose stack
```

### 7-Phase Sequence

| Phase | Action | Type |
|-------|--------|------|
| 1 | INSPECT - Read project files | Read |
| 2 | DETECT - Classify type, infer runtime | Read |
| 3 | MANIFEST - Write deploy.intent.yaml | Write |
| 4 | SELECT - Choose coolify or dokploy | Decision |
| 5 | READ-ONLY - Verify project, check name | Read |
| 6 | MUTATE - Create, set envs, deploy | Mutation |
| 7 | VERIFY - Poll status, check health | Read |

## Operating Rules (from OPERATING_RULES.md)

| ID | Rule | Violation Action |
|----|------|-----------------|
| OR-1 | No secret values in manifests | Abort, remove, report |
| OR-2 | No .env reading | Stop, report |
| OR-3 | Human approval gate | Wait for approval |
| OR-4 | Visibility default private | Default private, warn |
| OR-5 | No secret guessing | Stop, ask human |
| OR-6 | Pre-mutation read-only | Verify before mutate |
| OR-7 | Production preservation | Show diff, await yes |
| OR-8 | Validate before execute | Fix manifest first |
| OR-9 | External dependency warning | Always include |
| OR-10 | Deterministic output | Use structured format |

## Command Patterns (from COMMAND_PATTERNS.md)

17 reproducible command templates:

| ID | Purpose | Type |
|----|---------|------|
| CP-1 | Inspect project root | Read |
| CP-2 | Read package.json | Read |
| CP-3 | Read .env.example | Read |
| CP-4 | Detect exposed port | Read |
| CP-5 | Detect build commands | Read |
| CP-6 | Detect start commands | Read |
| CP-7 | Detect monorepo structure | Read |
| CP-8 | Detect compose services | Read |
| CP-9 | Verify project exists | Read |
| CP-10 | Check name availability | Read |
| CP-11 | Create application | Mutation |
| CP-12 | Set environment variables | Mutation |
| CP-13 | Assign domain | Mutation |
| CP-14 | Trigger deployment | Mutation |
| CP-15 | Poll deployment status | Read |
| CP-16 | Get and analyze logs | Read |
| CP-17 | Verify health endpoint | Read |

## Failure Playbooks (from EXAMPLES.md)

| Failure | Error Pattern | Fix |
|---------|--------------|-----|
| Build missing | No build script | Add to package.json or nixpacks.toml |
| Wrong output folder | dist/ not found | Verify build output path |
| Port mismatch | EADDRINUSE / refused | Match container EXPOSE to config |
| Domain not resolving | NXDOMAIN | Add DNS A record |
| Missing env vars | CONFIGURATION_MISSING | Set secrets in platform |

## Safety & Deployment Risks

| Risk | Mitigation |
|------|------------|
| Secret value leakage | OR-1 prohibits values; ${PLACEHOLDER} only |
| .env file exposure | OR-2 prohibits reading |
| Production modification | OR-7 requires diff approval |
| Wrong platform | Decision tree in OPERATING_RULES.md |
| Deployment failures | Structured output + failure playbooks |

## Examples

See `skill/EXAMPLES.md` for 7 complete examples:

1. Node.js single service → Coolify
2. Monorepo Dockerfile → Dokploy
3. Docker Compose stack → Dokploy
4. Failure: Build command missing
5. Failure: Port mismatch
6. Failure: Missing environment variables
7. Failure: Bad domain mapping

## Manifest Templates

Complete `deploy.intent.yaml` templates are in `templates/`. Each template is a realistic, production-ready manifest with all fields populated and documented with comments.

| Template | Kind | Description |
|----------|------|-------------|
| `templates/source-app.yaml` | `SourceApp` | Node.js API via nixpacks — JWT, PostgreSQL, health checks |
| `templates/static-site.yaml` | `StaticSite` | Vite + React static site — custom domains, env vars |
| `templates/dockerfile-app.yaml` | `DockerfileApp` | Custom Dockerfile — multi-stage, non-root user |
| `templates/compose-app.yaml` | `ComposeApp` | Multi-service stack — web, api, worker, db, redis |
| `templates/monorepo-app.yaml` | `SourceApp` | Monorepo sub-package — turbo/pnpm workspaces |

All templates:
- Use `${PLACEHOLDER}` syntax for secrets (never real values)
- Reference `shared/examples/` for additional reference manifests
- Support both Coolify and Dokploy targets

## Limitations

- Requires MCP servers (coolify-mcp or dokploy-mcp) to be configured
- Human-in-the-loop approval cannot be bypassed without CONFIRM=true
- Platform adapter must match target platform
- No rollback automation (manual via platform dashboard)
- Deterministic output may be verbose for simple deployments

## Roadmap

- [ ] Add rollback automation via MCP
- [ ] Add support for Kubernetes deployments
- [ ] Add deployment cost estimation
- [ ] Add automatic secret rotation recommendations
- [ ] Add multi-region deployment support

## Related Repositories

<!-- Update these URLs before publishing. Replace REPLACE_WITH_ORG with your GitHub organization. -->

- [coolify-mcp](https://github.com/REPLACE_WITH_ORG/coolify-mcp) — MCP server for Coolify
- [dokploy-mcp](https://github.com/REPLACE_WITH_ORG/dokploy-mcp) — MCP server for Dokploy
- [claude-skill-autodeploy](https://github.com/REPLACE_WITH_ORG/claude-skill-autodeploy) — Claude Code deployment skill
- [opencode-skill-autodeploy](https://github.com/REPLACE_WITH_ORG/opencode-skill-autodeploy) — OpenCode deployment skill

## License

MIT License — see [LICENSE](LICENSE) file for details.
