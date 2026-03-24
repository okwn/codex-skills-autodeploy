# Codex Auto-Deploy Command Patterns

Reproducible command templates for every detection and deployment task.

---

## CP-1: Inspect Project Root

```bash
ls -la
```

**Expected Output:** List all files in project root
**Detection:**
- `package.json` → Node.js project
- `requirements.txt` → Python project
- `go.mod` → Go project
- `composer.json` → PHP project
- `Dockerfile` / `Dockerfile.prod` → Dockerfile-based
- `docker-compose.yml` → Compose stack
- `.env.example` → Env var hints

---

## CP-2: Read package.json

```bash
cat package.json
```

**Expected Output:** JSON with name, version, scripts, dependencies

**Detection Patterns:**
```
"engines": { "node": ">=18" }  → runtime.version: "18"
"scripts": { "build": "..." }   → buildCommand: <value>
"scripts": { "start": "..." }   → startCommand: <value>
"dependencies": { ... }          → Required env vars
```

**Extract:**
```javascript
const pkg = JSON.parse(cat("package.json"))
name = pkg.name
version = pkg.engines?.node || "latest"
buildCmd = pkg.scripts?.build || "none"
startCmd = pkg.scripts?.start || "none"
```

---

## CP-3: Read .env.example

```bash
cat .env.example 2>/dev/null || echo "NO_ENV_EXAMPLE"
```

**Expected Output:** Key=value pairs

**Detection Patterns:**
```
DATABASE_URL=...     → secret: DATABASE_URL
REDIS_URL=...       → secret: REDIS_URL
JWT_SECRET=...      → secret: JWT_SECRET
NODE_ENV=production → env: NODE_ENV
PORT=3000           → port: 3000
```

**Classification:**
- Contains `PASSWORD`, `SECRET`, `KEY`, `URL`, `TOKEN` → **Secret**
- Build-time only (`NODE_ENV=production`) → **Build-time env**
- Public config (`PORT`, `APP_NAME`) → **Runtime env**

---

## CP-4: Detect Exposed Port

```bash
# Check Dockerfile EXPOSE
grep -i "^EXPOSE" Dockerfile 2>/dev/null

# Check docker-compose ports
grep -A5 "ports:" docker-compose.yml 2>/dev/null | grep "- "

# Check package.json for PORT
grep -i "PORT" package.json 2>/dev/null

# Check start script for port
grep -oE "[0-9]{4,5}" package.json 2>/dev/null | sort -u
```

**Port Priority:**
1. `EXPOSE` in Dockerfile (authoritative)
2. `ports:` in docker-compose.yml (host:container)
3. `PORT` env var default
4. Framework defaults:
   - Node.js: 3000, 8080
   - Python: 8000, 5000
   - Go: 8080, 3000
   - PHP: 8080, 3000

---

## CP-5: Detect Build Commands

```bash
# From package.json scripts
cat package.json | jq -r '.scripts | to_entries | map("\(.key): \(.value)") | .[]'

# Check for build scripts
grep -E "build|compile|compile" package.json 2>/dev/null

# Check nixpacks config
cat nixpacks.toml 2>/dev/null || echo "NO_NIXPACKS"
```

**Node.js Patterns:**
```
npm run build    → buildCommand: npm run build
npm run compile  → buildCommand: npm run compile
none             → buildCommand: "none" (prebuilt)
```

**Python Patterns:**
```
pip install -r requirements.txt → buildCommand: pip install -r requirements.txt
python -m pip install...        → buildCommand: python -m pip install...
```

---

## CP-6: Detect Start Commands

```bash
# From package.json scripts
cat package.json | jq -r '.scripts.start // .scripts.dev // "none"'

# From Dockerfile CMD/ENTRYPOINT
grep -E "^CMD|^ENTRYPOINT" Dockerfile 2>/dev/null

# From docker-compose.yml
grep -A2 "command:" docker-compose.yml 2>/dev/null
```

**Start Command Patterns:**
```
node dist/index.js    → Direct node execution
npm start             → npm script
python app.py         → Direct python
./binary              → Compiled binary
```

---

## CP-7: Detect Monorepo Structure

```bash
# List root directory
ls -la

# Check for common monorepo patterns
ls -d */ 2>/dev/null

# Check for workspace configs
cat package.json | jq -r '.workspaces // empty'
cat lerna.json 2>/dev/null || echo "NO_LERNA"
cat nx.json 2>/dev/null || echo "NO_NX"
cat turbo.json 2>/dev/null || echo "NO_TURBO"
```

**Monorepo Indicators:**
```
package.json workspaces  → npm/yarn workspaces
lerna.json              → Lerna monorepo
nx.json                 → Nx monorepo
turbo.json              → Turborepo
services/               → services directory pattern
apps/                   → apps directory pattern
packages/               → packages directory pattern
```

**Monorepo Path Extraction:**
```
repository: owner/monorepo
path: /services/api        (from user request or detection)
```

---

## CP-8: Detect Compose Services

```bash
cat docker-compose.yml
```

**Expected Output:** YAML with services

**Service Classification:**
```yaml
services:
  web:
    build: .              → BUILT service (needs build)
    image: node:18-alpine  → PREBUILT service (just pull)
    ports:                → Exposed ports
    environment:          → Env vars
    depends_on:           → Dependencies
    volumes:              → Persistent volumes
    healthcheck:          → Health check config
```

**Service Analysis:**
```
build: .                  → kind: built
image: postgres:15        → kind: external
ports: ["3000:3000"]       → port: 3000 (host mapping)
depends_on: [db, redis]   → dependencies: [db, redis]
volumes: [pg_data:]       → persistent: true
healthcheck:              → health check available
```

---

## CP-9: Verify Project Exists (Read-Only)

```typescript
// MCP call - read only
const { projects } = await mcp.list_projects({})

// Verify projectId matches expected
const targetProject = projects.find(p => p.id === process.env.COOLIFY_PROJECT_ID)
if (!targetProject) {
  throw new Error(`Project ${process.env.COOLIFY_PROJECT_ID} not found`)
}
```

**Pre-Mutation Check:** Always run before creating any application.

---

## CP-10: Check Application Name Availability (Read-Only)

```typescript
// MCP call - read only
const { applications } = await mcp.list_applications({
  projectId: process.env.COOLIFY_PROJECT_ID
})

const nameExists = applications.some(a => a.name === manifest.metadata.name)
if (nameExists) {
  throw new Error(`Application '${manifest.metadata.name}' already exists`)
}
```

**Pre-Mutation Check:** Prevents accidental overwrites.

---

## CP-11: Create Application (Mutation)

```typescript
// Determine call based on kind
switch (manifest.kind) {
  case "SourceApp":
    await mcp.create_application_public_repo({
      projectId: process.env.COOLIFY_PROJECT_ID,
      name: manifest.metadata.name,
      repository: manifest.spec.source.repository,
      branch: manifest.spec.source.branch || "main",
      buildStrategy: "nixpacks",
      port: manifest.spec.runtimeConfig.port
    })
    break

  case "DockerfileApp":
    await mcp.create_application_dockerfile({
      projectId: process.env.DOKPLOY_PROJECT_ID,
      name: manifest.metadata.name,
      repository: manifest.spec.source.repository,
      branch: manifest.spec.source.branch || "main",
      dockerfileLocation: manifest.spec.build.dockerfile || "./Dockerfile",
      port: manifest.spec.runtimeConfig.port
    })
    break

  case "ComposeApp":
    await mcp.create_compose({
      projectId: process.env.DOKPLOY_PROJECT_ID,
      name: manifest.metadata.name,
      composeFile: composeFileContent  // from file
    })
    break

  case "StaticSite":
    await mcp.create_application_public_repo({
      projectId: process.env.COOLIFY_PROJECT_ID,
      name: manifest.metadata.name,
      repository: manifest.spec.source.repository,
      branch: manifest.spec.source.branch || "main",
      buildStrategy: "nixpacks",
      port: manifest.spec.runtimeConfig.port
    })
    break
}
```

---

## CP-12: Set Environment Variables (Mutation)

```typescript
// Separate secrets from non-secrets
const envVars = manifest.spec.env.map(e => ({
  key: e.key,
  value: e.value,
  isSecret: false
}))

const secrets = manifest.spec.secrets.map(s => ({
  key: s.key,
  value: s.placeholder,  // ${DATABASE_URL} - actual value set in dashboard
  isSecret: true
}))

await mcp.bulk_set_envs({
  applicationId: appId,
  envVars: [...envVars, ...secrets]
})
```

---

## CP-13: Assign Domain (Mutation)

```typescript
if (manifest.spec.domains?.[0]) {
  await mcp.assign_domain({
    applicationId: appId,
    fqdn: manifest.spec.domains[0].fqdn,
    https: manifest.spec.domains[0].https ?? true
  })
}
```

**Only if domain configured in manifest.**

---

## CP-14: Trigger Deployment (Mutation)

```typescript
await mcp.trigger_deploy({
  applicationId: appId,
  forceRebuild: manifest.kind === "DockerfileApp"  // Always rebuild for Dockerfile
})
```

---

## CP-15: Poll Deployment Status (Read-Only)

```typescript
async function pollDeployment(appId: string, timeoutMs = 300000) {
  const start = Date.now()

  while (Date.now() - start < timeoutMs) {
    const { deployment } = await mcp.get_deployment_status({ applicationId: appId })

    switch (deployment.status) {
      case "completed":
        return { success: true, deployment }
      case "failed":
        return { success: false, error: "Deployment failed", deployment }
      case "cancelled":
        return { success: false, error: "Deployment cancelled", deployment }
    }

    await sleep(10000)  // 10 second intervals
  }

  return { success: false, error: "Deployment timeout" }
}
```

---

## CP-16: Get and Analyze Logs (Read-Only)

```typescript
const { logs } = await mcp.get_logs({
  applicationId: appId,
  tail: 100,
  stream: "app"
})

// Search for error patterns
const errors = {
  MODULE_NOT_FOUND: logs.includes("Module not found"),
  ECONNREFUSED: logs.includes("ECONNREFUSED"),
  EADDRINUSE: logs.includes("EADDRINUSE"),
  OOM: logs.includes("OOM") || logs.includes("out of memory"),
  PORT_MISMATCH: logs.includes("Port") && logs.includes("in use")
}
```

---

## CP-17: Verify Health Endpoint (Read-Only)

```typescript
async function verifyHealth(url: string) {
  try {
    const res = await fetch(url + "/health", {
      redirect: "follow",
      signal: AbortSignal.timeout(10000)
    })
    return {
      healthy: res.status === 200,
      status: res.status,
      url: url + "/health"
    }
  } catch (e) {
    return { healthy: false, error: e.message }
  }
}
```

---

## Command Pattern Summary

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
