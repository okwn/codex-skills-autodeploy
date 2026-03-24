# Codex Autodeploy Skill Roadmap

> **Current status: `0.1.0-alpha`**. This skill provides deterministic deployment guidance for Codex CLI and similar coding agents. It is not a standalone deployment tool — it depends on `coolify-mcp` or `dokploy-mcp` being configured.

## Implemented (v0.1.0-alpha)

### Skill Structure
- [x] `SKILL.md` — Overview, activation, classification
- [x] `OPERATING_RULES.md` — OR-1 through OR-10 (mandatory rules)
- [x] `COMMAND_PATTERNS.md` — CP-1 through CP-17 (reproducible commands)
- [x] `EXAMPLES.md` — 7 complete examples with structured output

### 7-Phase Workflow
- [x] PHASE 1: INSPECT — Read project files
- [x] PHASE 2: DETECT — Classify type, infer runtime
- [x] PHASE 3: MANIFEST — Write `deploy.intent.yaml`
- [x] PHASE 4: SELECT — Choose coolify or dokploy
- [x] PHASE 5: READ-ONLY — Verify project, check name
- [x] PHASE 6: MUTATE — Create, set envs, deploy
- [x] PHASE 7: VERIFY — Poll status, check health

### Templates
- [x] `templates/source-app.yaml` — Express.js API
- [x] `templates/static-site.yaml` — Vite + React
- [x] `templates/dockerfile-app.yaml` — Custom Dockerfile
- [x] `templates/compose-app.yaml` — Multi-service compose
- [x] `templates/monorepo-app.yaml` — Monorepo sub-package

### Failure Playbooks
- [x] Build command missing
- [x] Port mismatch
- [x] Missing environment variables
- [x] Bad domain mapping

## Planned Additions

### v0.2.0 — Operational Commands
- [ ] Rollback command pattern (via platform API)
- [ ] Deployment status command
- [ ] Log streaming command
- [ ] Environment promotion patterns

### v0.3.0 — Advanced Patterns
- [ ] Canary deployment command patterns
- [ ] Blue-green deployment patterns
- [ ] Secret rotation workflow

### v0.4.0 — Multi-Platform
- [ ] Kubernetes deployment patterns
- [ ] AWS ECS patterns
- [ ] Railway/Render/Netlify patterns

## Known Limitations

- Depends on `coolify-mcp` or `dokploy-mcp` being configured
- Deterministic output may be verbose for simple deployments
- Operating rules cannot be bypassed without `CONFIRM=true`
- Rollback requires platform dashboard access (no dedicated rollback endpoint yet)
