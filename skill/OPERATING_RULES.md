# Codex Auto-Deploy Operating Rules

These are **mandatory rules** for every Codex deployment session. Violations must be logged and reported, not silently corrected.

---

## OR-1: Secret Value Prohibition

**Rule:** No secret values (passwords, API keys, connection strings) may appear in any manifest file.

**Enforcement:**
```yaml
# ✅ CORRECT - placeholder only
secrets:
  - key: DATABASE_URL
    placeholder: ${DATABASE_URL}

# ❌ INCORRECT - actual value
secrets:
  - key: DATABASE_URL
    value: postgresql://admin:secret123@host:5432/db
```

**On Violation:**
1. Abort operation immediately
2. Remove value from any written file
3. Log: `[OR-1 VIOLATION] Secret value detected in manifest`
4. Report to human with correction instructions

---

## OR-2: Env File Access Restriction

**Rule:** Never read `.env`, `.env.local`, `.env.production`, or any file containing actual secret values.

**Permitted:**
- `.env.example`
- `.env.sample`
- `.env.template`
- Any file with `example`, `sample`, or `template` in name

**Forbidden:**
- `.env`
- `.env.*.local`
- `.env.production`
- Any file without `example`/`sample`/`template`

**On Violation:**
1. Stop reading immediately
2. Log: `[OR-2 VIOLATION] Attempted to read .env file`
3. Report: "Cannot read .env files. Use .env.example instead."

---

## OR-3: Human Approval Gate

**Rule:** No mutation operations (create, update, delete) until human approves the manifest.

**Mutation Operations:**
- `create_application_*`
- `bulk_set_envs`
- `assign_domain`
- `trigger_deploy`
- `delete_application`
- `remove_domain`

**Read-Only Operations (safe):**
- `list_projects`
- `list_applications`
- `get_application`
- `get_logs`
- `get_deployment_status`
- `get_env_vars`

**Approval Required:**
1. Present full manifest to human
2. List all secrets with placeholder pattern
3. List external dependencies
4. Wait for explicit `yes` or `approve`

**Exception:** If `CONFIRM=true` is set in task config, skip interactive approval but still log the decision.

---

## OR-4: Visibility Default

**Rule:** Applications default to `visibility: private`. Never expose publicly without explicit manifest setting.

**Enforcement:**
```yaml
# Explicit private
runtimeConfig:
  visibility: private  # ✅ Correct

# Explicit public (intended)
runtimeConfig:
  visibility: public   # ✅ Correct (intentional)

# Omitted (defaults to private)
runtimeConfig:
  # visibility omitted → treat as private
```

**On Violation:**
1. Default to private
2. Log: `[OR-4] Visibility not specified, defaulting to private`
3. Report to human: "Visibility defaults to private. Set `visibility: public` in manifest to expose."

---

## OR-5: No Secret Value Guessing

**Rule:** Never fabricate connection strings, passwords, or API keys.

**Allowed:**
- Use placeholder: `${DATABASE_URL}`
- Ask human: "What is your DATABASE_URL?"
- Show format: `postgresql://user:pass@host:5432/dbname`

**Forbidden:**
- Inventing `localhost` URLs
- Making up passwords
- Fabricating API keys

**On Violation:**
1. Stop operation
2. Log: `[OR-5 VIOLATION] Attempted to guess secret value`
3. Ask human for actual value

---

## OR-6: Pre-Mutation Read-Only Verification

**Rule:** Always run read-only checks before any mutation.

**Sequence:**
```
1. Read project files (INSPECT phase)
2. Generate manifest (MANIFEST phase)
3. Run read-only checks (READ-ONLY phase):
   - list_projects (verify target project exists)
   - get_application (verify no duplicate name)
4. If checks pass → MUTATE phase
5. If checks fail → Report failure, do not mutate
```

**Forbidden:** `create_application` without first verifying the project exists and the name is available.

---

## OR-7: Production Preservation

**Rule:** Do not modify existing production application settings without explicit diff approval.

**Detection:** If `get_application` returns existing config with same name.

**Required Actions:**
1. Compare proposed manifest vs existing config
2. Show diff to human:
   ```
   Changes for 'production-api':
   - port: 3000 → 4000 (CHANGE)
   - memory: 512m → 1Gi (INCREASE)
   - env.DATABASE_URL: set (NEW)
   ```
3. Await explicit `yes` before applying changes

---

## OR-8: Validation Before Execute

**Rule:** Validate manifest structure before calling any MCP tool.

**Required Checks:**
```
[ ] apiVersion: deploy-intent/v1
[ ] kind: SourceApp | DockerfileApp | ComposeApp | StaticSite
[ ] metadata.name: non-empty string
[ ] spec.source.repository: non-empty string
[ ] spec.targets[0].platform: coolify | dokploy
[ ] spec.runtimeConfig.port: number 1-65535
[ ] All secrets use ${PLACEHOLDER} pattern
[ ] No actual secret values
```

**On Violation:**
1. Report validation errors
2. Do not proceed to MUTATE phase
3. Fix manifest before continuing

---

## OR-9: External Dependency Disclosure

**Rule:** Always warn about services the deployment depends on that are not managed by the manifest.

**Required Warning Format:**
```
⚠️  EXTERNAL DEPENDENCIES

This deployment requires services NOT managed by this manifest:

| Service | Type | Required Action |
|---------|------|-----------------|
| PostgreSQL | External | Set DATABASE_URL secret |
| Redis | External | Set REDIS_URL secret |

The deployment will succeed but the application will not function
until these secrets are configured in the platform dashboard.
```

---

## OR-10: Deterministic Output

**Rule:** All agent output must follow the structured format for reproducibility.

**Required Format:**
```
## [PHASE] <Action>

**Status:** <pending|in-progress|success|failure>

**Files Read:**
- <file path>

**Detection:**
- <key>: <value>

**Next Action:** <what happens next>
```

**Log All Significant Actions:**
```
[T+00:00] INSPECT: Starting project scan
[T+00:01] INSPECT: Found package.json (Node.js 18)
[T+00:02] DETECT: Project type = SourceApp
[T+00:03] MANIFEST: Generated deploy.intent.yaml
[T+00:04] READ-ONLY: Verifying project exists
[T+00:05] READ-ONLY: Checking name availability
[T+00:06] MUTATE: Awaiting human approval
[T+00:07] MUTATE: Creating application
[T+00:08] MUTATE: Setting environment variables
[T+00:09] MUTATE: Triggering deployment
[T+00:10] VERIFY: Polling status...
[T+00:45] VERIFY: Deployment successful
```

---

## Rule Summary Table

| ID | Rule | Violation Action |
|----|------|-----------------|
| OR-1 | No secret values | Abort, remove, report |
| OR-2 | No .env reading | Stop, report |
| OR-3 | Human approval gate | Wait for approval |
| OR-4 | Visibility default private | Default private, warn |
| OR-5 | No secret guessing | Stop, ask human |
| OR-6 | Pre-mutation read-only | Verify before mutate |
| OR-7 | Production preservation | Show diff, await yes |
| OR-8 | Validate before execute | Fix manifest first |
| OR-9 | External dependency warning | Always include |
| OR-10 | Deterministic output | Use structured format |
