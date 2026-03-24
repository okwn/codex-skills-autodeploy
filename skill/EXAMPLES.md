# Codex Auto-Deploy Examples

Complete end-to-end deployment examples with structured output.

---

## Example 1: Node.js Single Service → Coolify

### Human Request

```
> deploy my express api to coolify
```

### Phase 1: INSPECT

```
## [INSPECT] Project Scan

**Status:** in-progress

**Files Read:**
- package.json
- .env.example

**Detection:**
- Project root: /workspace/my-express-api
- Files found: package.json, .env.example, src/, dist/

**Next Action:** Classify project type
```

**Command:**
```bash
ls -la && cat package.json && cat .env.example
```

**Output:**
```json
{
  "name": "my-express-api",
  "version": "1.0.0",
  "engines": { "node": ">=18" },
  "scripts": {
    "build": "tsc",
    "start": "node dist/index.js"
  },
  "dependencies": {
    "express": "^4.18",
    "pg": "^8.11",
    "dotenv": "^16.0"
  }
}
```

```
DATABASE_URL=postgresql://user:pass@host:5432/mydb
NODE_ENV=production
PORT=3000
```

### Phase 2: DETECT

```
## [DETECT] Project Classification

**Status:** success

**Classification:**
- kind: SourceApp
- language: node
- version: "18"
- packageManager: npm
- buildCommand: npm run build
- startCommand: node dist/index.js
- port: 3000

**Environment Variables:**
- DATABASE_URL (secret)
- NODE_ENV (build-time)

**External Dependencies:**
- PostgreSQL (DATABASE_URL)

**Next Action:** Generate manifest
```

### Phase 3: MANIFEST

```
## [MANIFEST] Generate deploy.intent.yaml

**Status:** success

**File Written:** deploy.intent.yaml

**Content:**
```yaml
apiVersion: deploy-intent/v1
kind: SourceApp

metadata:
  name: my-express-api
  description: Express REST API with PostgreSQL

spec:
  source:
    provider: github
    repository: owner/my-express-api
    branch: main

  runtime:
    language: node
    version: "18"
    packageManager: npm

  build:
    strategy: nixpacks
    buildCommand: npm run build
    startCommand: node dist/index.js

  runtimeConfig:
    port: 3000
    visibility: private
    healthCheck:
      type: http
      path: /health
      intervalSeconds: 30
      timeoutSeconds: 10
      retries: 3
    resources:
      memoryLimit: 512m
      cpuLimit: "0.5"

  env:
    - key: NODE_ENV
      value: production

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}
      description: PostgreSQL connection string

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

**Next Action:** Present to human for approval
```

### Phase 4: Human Approval

```
## [APPROVAL] Awaiting Human Confirmation

**Project:** my-express-api
**Platform:** Coolify (Node.js + Nixpacks)

**Secrets Required:**
- DATABASE_URL (placeholder: ${DATABASE_URL})

**External Dependencies:**
- PostgreSQL (must be provided externally)

**Changes:**
- Create new application
- Set 2 environment variables
- No domain assignment

⚠️  This deployment is PRIVATE (visibility: private)

Approve deployment? (yes/no)
```

Human types: `yes`

### Phase 5: READ-ONLY

```
## [READ-ONLY] Verification Checks

**Status:** in-progress

**Checks:**
- [ ] Verify project exists: projectId=${COOLIFY_PROJECT_ID}
- [ ] Check application name availability: my-express-api
- [ ] Validate manifest structure
```

```typescript
const { projects } = await mcp.list_projects({})
const targetProject = projects.find(p => p.id === process.env.COOLIFY_PROJECT_ID)
// → Project found ✅

const { applications } = await mcp.list_applications({ projectId: process.env.COOLIFY_PROJECT_ID })
const nameExists = applications.some(a => a.name === "my-express-api")
// → Name available ✅
```

```
**Checks:**
- [x] Verify project exists: projectId=${COOLIFY_PROJECT_ID} ✅
- [x] Check application name availability: my-express-api ✅
- [x] Validate manifest structure ✅

**Next Action:** Proceed to mutation phase
```

### Phase 6: MUTATE

```
## [MUTATE] Create Application

**Status:** in-progress
```

```typescript
const app = await mcp.create_application_public_repo({
  projectId: process.env.COOLIFY_PROJECT_ID,
  name: "my-express-api",
  repository: "owner/my-express-api",
  branch: "main",
  buildStrategy: "nixpacks",
  port: 3000
})
// → Application created: app_abc123
```

```
**Status:** success
**Application ID:** app_abc123
```

---

```
## [MUTATE] Set Environment Variables

**Status:** in-progress
```

```typescript
await mcp.bulk_set_envs({
  applicationId: "app_abc123",
  envVars: [
    { key: "NODE_ENV", value: "production", isSecret: false },
    { key: "DATABASE_URL", value: "${DATABASE_URL}", isSecret: true }
  ]
})
```

```
**Status:** success
**Variables Set:** 2
```

---

```
## [MUTATE] Trigger Deployment

**Status:** in-progress
```

```typescript
await mcp.trigger_deploy({
  applicationId: "app_abc123"
})
```

```
**Status:** success
**Deployment ID:** dep_xyz789
```

### Phase 7: VERIFY

```
## [VERIFY] Poll Deployment Status

**Status:** in-progress

**Deployment ID:** dep_xyz789
**Started:** T+00:00
```

```typescript
// Poll every 10 seconds for up to 5 minutes
for (let i = 0; i < 30; i++) {
  await sleep(10000)
  const { deployment } = await mcp.get_deployment_status({ applicationId: "app_abc123" })

  if (deployment.status === "completed") {
    // → Deployment completed at T+00:45
  }
  if (deployment.status === "failed") {
    // → Deployment failed
  }
}
```

```
**Status:** success
**Duration:** 45 seconds
**Result:** completed
```

---

```
## [VERIFY] Health Check

**Status:** in-progress

**Endpoint:** http://server:3000/health
```

```typescript
const health = await verifyHealth("http://server:3000")
// → { healthy: true, status: 200 }
```

```
**Status:** success
**Health:** ✅ Passed (200 OK)
```

---

```
## [RESULT] Deployment Successful

**Application:** my-express-api
**URL:** http://server:3000
**Platform:** Coolify
**Status:** ✅ Deployed and healthy

**Deployment:**
- ID: dep_xyz789
- Duration: 45s
- Health check: ✅ Passed

**⚠️  Action Required:**
Set DATABASE_URL secret in Coolify dashboard for the application to function.

**Next Steps:**
1. Visit http://server:3000 to verify
2. Set DATABASE_URL in Secrets section
3. Check logs if issues arise
```

---

## Example 2: Monorepo Dockerfile → Dokploy

### Human Request

```
> deploy the api service from services/api in my monorepo
```

### Phase 1: INSPECT

```
## [INSPECT] Monorepo Scan

**Status:** in-progress

**Files Read:**
- services/api/package.json
- services/api/Dockerfile.prod
- services/api/.env.example
```

**Monorepo Indicators:**
- `services/` directory detected
- `Dockerfile.prod` in services/api

### Phase 2: DETECT

```
## [DETECT] Project Classification

**Status:** success

**Classification:**
- kind: DockerfileApp
- path: /services/api
- language: docker
- dockerfile: ./services/api/Dockerfile.prod
- context: ./services/api
- port: 4000

**From Dockerfile.prod:**
- Base image: node:20-alpine
- Multi-stage: yes
- Non-root user: yes

**Secrets Detected:**
- DATABASE_URL (external)
- REDIS_URL (external)

**Next Action:** Generate manifest
```

### Phase 3: MANIFEST

```
## [MANIFEST] Generate deploy.intent.yaml

**File Written:** deploy.intent.yaml
```

```yaml
apiVersion: deploy-intent/v1
kind: DockerfileApp

metadata:
  name: monorepo-api
  description: API service from monorepo

spec:
  source:
    provider: github
    repository: owner/my-monorepo
    branch: main
    path: /services/api

  runtime:
    language: docker

  build:
    strategy: dockerfile
    dockerfile: ./services/api/Dockerfile.prod
    context: ./services/api

  runtimeConfig:
    port: 4000
    visibility: private
    healthCheck:
      type: http
      path: /health
      intervalSeconds: 30
      timeoutSeconds: 10
      retries: 3

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}
    - key: REDIS_URL
      placeholder: ${REDIS_URL}

  targets:
    - platform: dokploy
      projectId: ${DOKPLOY_PROJECT_ID}
```

### Phase 4: Human Approval

```
## [APPROVAL] Awaiting Human Confirmation

**Project:** monorepo-api
**Platform:** Dokploy (Dockerfile in monorepo)

**Path:** /services/api in owner/my-monorepo

**⚠️  Platform Change:**
Switching to Dokploy because: Custom Dockerfile requires dockerfile strategy

**Secrets Required:**
- DATABASE_URL (${DATABASE_URL})
- REDIS_URL (${REDIS_URL})

Approve? (yes/no)
```

Human types: `yes`

### Phases 5-7

```
## [READ-ONLY] Verification → ## [MUTATE] Deploy → ## [VERIFY] Complete

[Same pattern as Example 1]

**Result:** ✅ Deployment Successful
**URL:** http://server:4000
**Platform:** Dokploy
**Build:** Custom Dockerfile (1m 30s)
```

---

## Example 3: Docker Compose Stack → Dokploy

### Human Request

```
> deploy this compose stack
```

### Phase 1: INSPECT

```bash
cat docker-compose.yml
```

**Output:**
```yaml
version: '3.8'
services:
  web:
    build: .
    ports:
      - "3000:3000"
    environment:
      - DATABASE_URL=${DATABASE_URL}
    depends_on:
      db:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:3000/health"]

  db:
    image: postgres:15-alpine
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]

  redis:
    image: redis:7-alpine

volumes:
  postgres_data:
```

### Phase 2: DETECT

```
## [DETECT] Compose Classification

**Status:** success

**Kind:** ComposeApp
**Services:** 3 (web, db, redis)
**Built Services:** 1 (web)
**External Images:** 2 (postgres, redis)
**Volumes:** 1 (postgres_data)

**Service Analysis:**
- web: Node.js, port 3000, build required
- db: PostgreSQL 15, volume: postgres_data
- redis: Redis 7, no volume

**External Dependencies:** None (all managed by compose)

**Platform:** dokploy (persistent volumes for production)

**Next Action:** Generate manifest
```

### Phase 3: MANIFEST

```yaml
apiVersion: deploy-intent/v1
kind: ComposeApp

metadata:
  name: fullstack-app
  description: Next.js with PostgreSQL and Redis

spec:
  source:
    provider: github
    repository: owner/fullstack-app
    branch: main

  runtime:
    language: docker

  compose:
    file: ./docker-compose.yml

  runtimeConfig:
    visibility: public
    restartPolicy: unless-stopped
    resources:
      memoryLimit: 1Gi
      cpuLimit: "1"

  volumes:
    - name: postgres_data
      type: volume
      path: /var/lib/postgresql/data

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}

  targets:
    - platform: dokploy
      projectId: ${DOKPLOY_PROJECT_ID}
```

### Phase 4-7

```
**Result:** ✅ Deployment Successful

**Services:**
- web: ✅ Healthy
- db: ✅ Healthy (postgres_data mounted)
- redis: ✅ Healthy

**Volumes:**
- postgres_data: ✅ Created
```

---

## Example 4: Failure - Build Command Missing

### Human Request

```
> deploy my app
```

### Phase 1-2: INSPECT / DETECT

```
## [DETECT] Project Classification

**Status:** failure

**Error:** Build command not found

**Analysis:**
- package.json found
- No "build" script in scripts
- No "scripts" section at all

**package.json:**
```json
{
  "name": "broken-app",
  "version": "1.0.0",
  "scripts": {
    "start": "node index.js"
  }
}
```

**Problem:** No build step defined, but dist/ folder expected.

**Next Action:** Report failure with fix instructions
```

### Failure Report

```
## [FAILURE] Build Command Missing

**Error:** Cannot determine build command

**Problem:**
- No "build" script in package.json
- No nixpacks.toml
- No Dockerfile

**Options:**

1. Add build script to package.json:
```json
"scripts": {
  "build": "tsc || npm run build:js",
  "build:js": "esbuild src/index.js --bundle --outfile=dist/index.js"
}
```

2. Add nixpacks.toml:
```toml
[nixpacks]
buildPlan = "node_18"
```

3. Add Dockerfile with build step

**Which option would you like me to proceed with?**
```

Human selects option 1.

### Continuation

```
## [MANIFEST] Retry with build command

**Added to manifest:**
```yaml
build:
  strategy: nixpacks
  buildCommand: tsc
  startCommand: node dist/index.js
```

**Proceeding with deployment...**
```

---

## Example 5: Failure - Container Port Mismatch

### Phase: VERIFY

```
## [VERIFY] Health Check

**Status:** failure

**Error:** Connection refused on port 8080

**Problem:**
App is listening on port 3000 (inside container)
Platform is routing to port 8080 (mismatch)
```

### Diagnosis

```
## [DIAGNOSIS] Port Mismatch

**Error Pattern:** EADDRINUSE or connection refused

**Investigation:**
- Dockerfile EXPOSE: 3000
- Platform port config: 8080
- docker-compose ports: 3000:3000

**Root Cause:**
Container EXPOSE shows 3000, but platform is configured for 8080.

**Current (wrong):**
runtimeConfig.port: 8080

**Correct:**
runtimeConfig.port: 3000

**Fix Required:**
Update manifest to use port 3000 (from container EXPOSE).
```

### Recovery

```
## [RECOVERY] Port Mismatch Fix

**Action:** Update manifest

**Before:**
runtimeConfig.port: 8080

**After:**
runtimeConfig.port: 3000

**Redeploying...**
```

---

## Example 6: Failure - Missing Environment Variables

### Phase: VERIFY

```
## [VERIFY] Deployment Failed

**Error:** Application crash - CONFIGURATION_MISSING

**Logs:**
```
Error: DATABASE_URL is not defined
    at Database.connect (/app/src/db.js:12)
    at app.listen (/app/src/index.js:20)
```

**Diagnosis:**
Application requires DATABASE_URL but it was not set as a secret.
```

### Recovery

```
## [RECOVERY] Missing Secrets

**Missing:**
- DATABASE_URL

**Action Required:**
1. Set DATABASE_URL in platform dashboard
   Example: postgresql://user:pass@host:5432/dbname

2. Restart application

**Current manifest secrets:**
```yaml
secrets:
  - key: DATABASE_URL
    placeholder: ${DATABASE_URL}  # ← Not set in platform
```

**Manifest is correct. Platform secret is missing.**
```

---

## Example 7: Failure - Bad Domain Mapping

### Phase: VERIFY

```
## [VERIFY] Domain Check

**Status:** failure

**Error:** Domain not resolving

**Configured Domain:** api.example.com
**Expected IP:** 123.45.67.89
**Actual DNS:** NXDOMAIN
```

### Diagnosis

```
## [DIAGNOSIS] Domain Not Pointing to Server

**Domain:** api.example.com
**DNS Status:** Not found (NXDOMAIN)

**Problem:**
DNS A record for api.example.com does not point to the server.

**Required DNS:**
api.example.com → 123.45.67.89 (server IP)

**Verification:**
dig +short api.example.com
# → Returns empty

**Fix Required:**
1. Add A record in your DNS provider:
   api.example.com → 123.45.67.89

2. Wait for propagation (up to 24 hours)

3. Retry domain assignment
```

---

## Failure Playbook Summary

| Failure | Error Pattern | Fix |
|---------|--------------|-----|
| Build missing | No build script | Add to package.json or nixpacks.toml |
| Wrong output | dist/ not found | Verify build output path |
| Port mismatch | EADDRINUSE / refused | Match container EXPOSE to config |
| Domain not resolving | NXDOMAIN | Add DNS A record |
| Missing env vars | CONFIGURATION_MISSING | Set secrets in platform |
| Health check fail | Non-200 response | Fix /health endpoint |
| Build timeout | Timeout after 10min | Increase timeout, optimize build |
| OOM | Out of memory | Increase memoryLimit |
