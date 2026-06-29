# Phase 2 — Writing Custom Dockerfiles

**Block:** Foundation

## What

Write optimized, secure Dockerfiles for all 11 Online Boutique services from scratch. Each Dockerfile must use the correct base image for its language, run as non-root, and produce minimal attack surface.

## Why

The original repo's Dockerfiles work, but they are not optimized for production. A production Dockerfile must be small (faster pulls, less storage), secure (no root, no build tools in final image), and cache-friendly (layers ordered by change frequency).

## Prerequisites

- Phase 1 complete (you know each service's language and port)
- Docker installed and running
- Basic Dockerfile syntax knowledge

## Concept Overview

A Dockerfile is a recipe for building a container image. Think of it like a cooking recipe: each instruction (`FROM`, `RUN`, `COPY`) is a step, and each step creates a new layer in the image.

```
Dockerfile instructions flow:

FROM      → Start with a base image (like choosing your kitchen)
WORKDIR   → Set the working directory (like choosing your countertop)
COPY      → Copy files from host to image (like bringing ingredients)
RUN       → Execute commands during build (like chopping vegetables)
EXPOSE    → Document which port the app uses (like noting oven temp)
USER      → Run as non-root user (like wearing gloves for safety)
CMD       → Default command when container starts (like "serve the dish")
```

Multi-stage builds are the key to production images:

```
Stage 1: BUILD
  - Start with full language image (Go compiler, Maven, npm)
  - Install dependencies
  - Compile/build the application
  - Output: compiled binary or built artifact

Stage 2: RUNTIME
  - Start with minimal base image (scratch, distroless, alpine)
  - Copy ONLY the compiled artifact from Stage 1
  - No compiler, no build tools, no source code
  - Output: tiny, secure production image
```

## Basic Syntax / Commands

### Dockerfile Instruction Reference

| Instruction | Purpose | Example |
|---|---|---|
| `FROM` | Set the base image | `FROM golang:1.22-alpine AS builder` |
| `RUN` | Execute a command during build | `RUN go build -o app .` |
| `COPY` | Copy files from host to image | `COPY --from=builder /app/main /app/main` |
| `ADD` | Copy + auto-extract tar/remote URLs | `ADD https://example.com/file.tar.gz /tmp/` |
| `WORKDIR` | Set working directory | `WORKDIR /app` |
| `ENV` | Set environment variables | `ENV PORT=8080` |
| `EXPOSE` | Document listening port | `EXPOSE 8080` |
| `USER` | Run as specific user | `USER 1000:1000` |
| `CMD` | Default command (overrideable) | `CMD ["./app"]` |
| `ENTRYPOINT` | Fixed command (harder to override) | `ENTRYPOINT ["./app"]` |

### Single-Stage Dockerfile (Simple but NOT production-ready)

```dockerfile
# Simple Dockerfile — good for learning, bad for production
# Problem: includes compiler, build tools, source code in final image

FROM golang:1.22-alpine          # Base image with Go compiler

WORKDIR /app                      # All subsequent commands run here

COPY . .                          # Copy entire source code

RUN go build -o main .            # Compile the application

EXPOSE 8080                       # Document that app listens on 8080

CMD ["./main"]                    # Run the compiled binary
```

**Why this is bad for production:**
- Image size: ~400MB (includes Go compiler, gcc, git)
- Attack surface: compiler tools can be exploited
- Source code exposed: anyone can `docker exec` and read code
- No non-root user: runs as root inside container

### Multi-Stage Dockerfile (Production-Ready)

```dockerfile
# ============================================================
# STAGE 1: BUILD
# Full build environment — compiler, dependencies, source code
# This stage is discarded after build — only output matters
# ============================================================
FROM golang:1.22-alpine AS builder

WORKDIR /app

# Copy dependency files first (better caching)
COPY go.mod go.sum ./
RUN go mod download               # Download deps — cached unless go.mod changes

# Copy source code
COPY . .

# Build static binary (no dynamic linking — can run in scratch)
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o main .

# ============================================================
# STAGE 2: RUNTIME
# Minimal image — only the compiled binary
# No compiler, no source code, no build tools
# ============================================================
FROM scratch                      # Empty image — 0 bytes base

# Copy CA certificates for HTTPS (needed even in scratch)
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/

# Copy compiled binary from build stage
COPY --from=builder /app/main /main

# Run as non-root user (must create user in scratch — use distroless instead)
# For scratch, we use numeric UID directly
USER 65534:65534                  # nobody:nobody

EXPOSE 8080

ENTRYPOINT ["/main"]
```

**Why multi-stage is better:**
- Image size: ~15MB (vs 400MB single-stage)
- Attack surface: no shell, no compiler, no package manager
- Source code: not present in final image
- Build cache: `go mod download` cached unless dependencies change

### Non-Root User Example

```dockerfile
# Create a non-root user in Alpine-based image
RUN addgroup -g 1000 appgroup && \
    adduser -u 1000 -G appgroup -s /bin/sh -D appuser

# Switch to non-root user
USER appuser

# Now the container runs as UID 1000, not root
# Even if attacker escapes container, they are unprivileged on host
```

**Why never run as root in containers:**
- Container escape → attacker has root on host
- Many Kubernetes clusters enforce `runAsNonRoot: true`
- Principle of least privilege

## Base Image Choices Per Language

| Language | Development Base | Production Base | Why |
|---|---|---|---|
| Go | `golang:1.22-alpine` | `scratch` or `gcr.io/distroless/static` | Go compiles to static binary — no runtime needed |
| Python | `python:3.11-slim` | `python:3.11-slim` or `gcr.io/distroless/python3` | Python needs interpreter — cannot use scratch |
| Node.js | `node:18-alpine` | `node:18-alpine` | Alpine is small, has node runtime |
| Java | `eclipse-temurin:17-jdk-alpine` | `eclipse-temurin:17-jre-alpine` | JRE only (no JDK) in production |
| C#/.NET | `mcr.microsoft.com/dotnet/sdk:8.0` | `mcr.microsoft.com/dotnet/aspnet:8.0-alpine` | ASP.NET runtime only |

### Example: Go Service (frontend)

```dockerfile
# Build stage
FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -o frontend .

# Runtime stage
FROM gcr.io/distroless/static:nonroot
WORKDIR /app
COPY --from=builder /app/frontend /app/frontend
COPY --from=builder /app/static /app/static
COPY --from=builder /app/templates /app/templates
USER nonroot:nonroot
EXPOSE 8080
ENTRYPOINT ["/app/frontend"]
```

### Example: Python Service (emailservice)

```dockerfile
# Build stage
FROM python:3.11-slim AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .

# Runtime stage
FROM python:3.11-slim
WORKDIR /app
COPY --from=builder /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=builder /app /app
RUN groupadd -r appgroup && useradd -r -g appgroup appuser
USER appuser
EXPOSE 8080
CMD ["python", "email_server.py"]
```

### Example: Node.js Service (currencyservice)

```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
RUN addgroup -g 1000 nodegroup && adduser -u 1000 -G nodegroup -s /bin/sh -D nodeuser
USER nodeuser
EXPOSE 7000
CMD ["node", "server.js"]
```

### Example: Java Service (adservice)

```dockerfile
# Build stage
FROM eclipse-temurin:17-jdk-alpine AS builder
WORKDIR /app
COPY . .
RUN ./gradlew bootJar

# Runtime stage
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY --from=builder /app/build/libs/*.jar app.jar
RUN addgroup -g 1000 javagroup && adduser -u 1000 -G javagroup -s /bin/sh -D javauser
USER javauser
EXPOSE 9555
ENTRYPOINT ["java", "-jar", "app.jar"]
```

### Example: C# Service (cartservice)

```dockerfile
# Build stage
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS builder
WORKDIR /src
COPY . .
RUN dotnet restore
RUN dotnet publish -c Release -o /app/publish

# Runtime stage
FROM mcr.microsoft.com/dotnet/aspnet:8.0-alpine
WORKDIR /app
COPY --from=builder /app/publish .
RUN addgroup -g 1000 dotnetgroup && adduser -u 1000 -G dotnetgroup -s /bin/sh -D dotnetuser
USER dotnetuser
EXPOSE 7070
ENTRYPOINT ["dotnet", "cartservice.dll"]
```

## Trivy Security Scanning

### What Trivy Does

Trivy is a fast, comprehensive vulnerability scanner for containers. It scans:

- **OS packages** — CVEs in the base image (Alpine, Debian, etc.)
- **Application dependencies** — npm, pip, Maven, NuGet packages with known vulnerabilities
- **Misconfigurations** — Dockerfile best practices (e.g., running as root)
- **Secrets** — accidentally baked API keys, passwords

### Install Trivy

```bash
# macOS
brew install trivy

# Linux (Debian/Ubuntu)
sudo apt-get install trivy

# Docker (no install needed)
docker run aquasec/trivy image <image-name>
```

### Scan a Single Image

```bash
# Basic scan — shows all severities
trivy image aayushrai/online-boutique-frontend:v1.0.0

# Filter by severity (production standard)
trivy image --severity HIGH,CRITICAL aayushrai/online-boutique-frontend:v1.0.0

# Output as JSON for CI/CD integration
trivy image --format json --output report.json aayushrai/online-boutique-frontend:v1.0.0

# Scan Dockerfile before building (misconfigurations)
trivy config phases/phase-02-dockerfiles/dockerfiles/frontend/Dockerfile
```

### Reading Trivy Output

```
┌──────────────────┬────────────────┬──────────┬────────┬───────────────────┐
│     Library      │ Vulnerability  │ Severity │ Status │     Fixed In      │
├──────────────────┼────────────────┼──────────┼────────┼───────────────────┤
│ openssl          │ CVE-2024-1234  │ CRITICAL │ fixed  │ 3.0.12-r0         │
│ libssl3          │ CVE-2024-5678  │ HIGH     │ fixed  │ 3.0.12-r0         │
│ numpy            │ CVE-2024-9012  │ MEDIUM   │ fixed  │ 1.24.3            │
└──────────────────┴────────────────┴──────────┴────────┴───────────────────┘
```

**Severity levels:**
- **CRITICAL** — Exploitable remotely, full system compromise. Must fix before production.
- **HIGH** — Significant impact, likely exploitable. Must fix before production.
- **MEDIUM** — Moderate impact, harder to exploit. Fix in next sprint.
- **LOW** — Minor impact. Track but do not block deployment.
- **UNKNOWN** — Insufficient data. Investigate.

### Fix vs Accept Decision

| Severity | Action | Timeline |
|---|---|---|
| CRITICAL | Fix immediately — update base image or dependency | Before merge |
| HIGH | Fix before production — usually a version bump | Before deploy |
| MEDIUM | Schedule fix — update in next maintenance window | Next sprint |
| LOW | Track in backlog — low priority | As time permits |
| UNKNOWN | Investigate — may be false positive | Within a week |

**When to accept a vulnerability:**
- The vulnerable library is not used by your code path
- No fix is available (0-day) — document and monitor
- The vulnerability requires local access (not remote) and you have compensating controls

## Image Tagging Strategy

### Semver Format

```
v1.0.0   # Initial release — all services tagged together
v1.0.1   # Patch release — individual services may vary
v1.1.0   # Minor release — new features, backward compatible
v2.0.0   # Major release — breaking changes
```

### Why Never Use `:latest` in Production

```bash
# BAD — non-deterministic, cache issues, rollback impossible
FROM aayushrai/online-boutique-frontend:latest

# GOOD — explicit version, reproducible builds, easy rollback
FROM aayushrai/online-boutique-frontend:v1.0.0
```

**Problems with `:latest`:**
- Docker caches layers — latest might not pull the newest image
- Rollback is impossible — you do not know which version was running
- Different environments might run different "latest" images
- Debugging is harder — "what version is actually running?"

### Tag Flow in CI/CD

```
Developer pushes code
    → GitHub Actions builds image
    → Tags with Git SHA: aayushrai/online-boutique-frontend:abc1234
    → Tags with semver: aayushrai/online-boutique-frontend:v1.0.0
    → Pushes both tags to DockerHub
    → Deploy manifest references v1.0.0
```

## Approach

1. Write Dockerfile for **frontend** (Go + distroless) — test build
2. Write Dockerfile for **cartservice** (C# + alpine) — test build
3. Write Dockerfile for **productcatalogservice** (Go + distroless)
4. Write Dockerfile for **currencyservice** (Node.js + alpine)
5. Write Dockerfile for **paymentservice** (Node.js + alpine)
6. Write Dockerfile for **shippingservice** (Go + distroless)
7. Write Dockerfile for **emailservice** (Python + slim)
8. Write Dockerfile for **checkoutservice** (Go + distroless)
9. Write Dockerfile for **recommendationservice** (Python + slim)
10. Write Dockerfile for **adservice** (Java + JRE alpine)
11. Write Dockerfile for **loadgenerator** (Python + slim)
12. Run `make build-all` to verify all images build
13. Run `make scan-all` to check for vulnerabilities
14. Fix any CRITICAL or HIGH findings
15. Document base image choices and security decisions

## Tools Used

- Docker — container build tool
- Trivy — vulnerability scanner
- `docker build` — build images
- `docker images` — list built images
- `docker history` — inspect image layers

## Verify

```bash
# Build all images
make build-all

# Check image sizes (multi-stage should be much smaller)
docker images | grep aayushrai/online-boutique

# Verify non-root user
docker run --rm -it aayushrai/online-boutique-frontend:v1.0.0 whoami
# Expected: appuser (or numeric UID), NOT root

# Scan for vulnerabilities
make scan-all

# Check reports
cat phases/phase-02-dockerfiles/trivy-reports/frontend-v1.0.0.json
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `standard_init_linux.go:228: exec user process caused: no such file or directory` | Binary is dynamically linked but running in scratch | Build with `CGO_ENABLED=0` for Go, or use distroless instead of scratch |
| `permission denied` when running container | File copied as root but USER is non-root | Ensure `COPY` happens before `USER` switch, or `chown` the files |
| `ModuleNotFoundError` in Python container | Dependencies installed in build stage but not copied to runtime | Copy site-packages from builder: `COPY --from=builder /usr/local/lib/python3.11/site-packages ...` |
| Trivy reports HIGH severity in base image | Base image has outdated OS packages | Update base image: `docker pull golang:1.22-alpine` or switch to newer tag |
| Image is still large after multi-stage | Forgot to use `--from=builder` in COPY | Verify `COPY --from=builder` copies only the compiled artifact, not source code |

## Interview Questions

**Q1: What is the difference between COPY and ADD in a Dockerfile?**

`COPY` copies local files/directories from the build context to the image. `ADD` does the same but also auto-extracts tar archives and can download remote URLs. Best practice: use `COPY` for local files (explicit, predictable). Use `ADD` only when you need tar extraction or remote download. Overuse of `ADD` can lead to unexpected behavior (e.g., accidentally extracting a tar).

**Q2: Why use multi-stage builds?**

Multi-stage builds separate the build environment from the runtime environment. The build stage has compilers, build tools, and source code. The runtime stage has only the compiled artifact. Benefits: (1) smaller image size (15MB vs 400MB), (2) reduced attack surface (no compiler to exploit), (3) no source code in production image, (4) better layer caching (dependencies cached separately from source code).

**Q3: How do you handle a CRITICAL vulnerability in a base image with no fix available?**

First, verify the vulnerability is actually exploitable in your code path (Trivy shows which library is affected). If the vulnerable component is not used, document the risk acceptance. If it is used, consider: (1) switching to a different base image (e.g., from Alpine to Debian), (2) compiling from source with the patch, (3) adding a compensating control (network policy, WAF rule), (4) monitoring for exploitation attempts. Never silently ignore a CRITICAL finding.