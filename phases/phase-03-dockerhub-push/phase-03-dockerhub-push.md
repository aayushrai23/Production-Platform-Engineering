# Phase 3 — DockerHub Push + Image Tagging Strategy

**Block:** Foundation

## What

Build all 11 Docker images, tag them with semantic versioning, scan for vulnerabilities with Trivy, and push to DockerHub.

## Why

A container registry is the single source of truth for what runs in production. Without a registry, Kubernetes cannot pull images. Without proper tagging, rollbacks are impossible. Without scanning, vulnerabilities reach production.

## Prerequisites

- Phase 2 complete (all Dockerfiles written and tested)
- DockerHub account created (`aayushrai`)
- Docker logged in: `docker login`
- Trivy installed

## Concept Overview

```
Local Build → Tag with Semver → Trivy Scan → Push to Registry
     ↑                                              ↓
   Source Code                                Kubernetes Pull
```

**Image naming convention:**

```
<registry>/<app>-<service>:<tag>
aayushrai/online-boutique-frontend:v1.0.0
```

**Tagging strategy:**

- `v1.0.0` — Release version (immutable, used in production)
- `v1.0.0-<git-sha>` — Build provenance (traceable to commit)
- `latest` — Development only (never in production manifests)

## Basic Syntax / Commands

```bash
# Build a single image
docker build -t aayushrai/online-boutique-frontend:v1.0.0 \
  -f phases/phase-02-dockerfiles/dockerfiles/frontend/Dockerfile \
  applications/online-boutique/upstream/src/frontend/

# Tag with additional label
docker tag aayushrai/online-boutique-frontend:v1.0.0 \
  aayushrai/online-boutique-frontend:latest

# Scan before push
trivy image --severity HIGH,CRITICAL aayushrai/online-boutique-frontend:v1.0.0

# Push to DockerHub
docker push aayushrai/online-boutique-frontend:v1.0.0

# Verify push
docker pull aayushrai/online-boutique-frontend:v1.0.0
```

## Approach

1. Write `build-all.sh` script to build all 11 images
2. Write `push-all.sh` script to push all 11 images
3. Integrate Trivy scan into build pipeline (fail on CRITICAL)
4. Tag with both semver and Git SHA
5. Push to DockerHub
6. Verify images are pullable
7. Document image sizes and scan results

## Tools Used

- Docker — build and push
- DockerHub — container registry
- Trivy — vulnerability scanning
- Bash scripts — automation

## Verify

```bash
# Build all
make build-all

# Scan all
make scan-all

# Push all
make push-all

# Verify on DockerHub
open https://hub.docker.com/u/aayushrai

# Pull test
docker pull aayushrai/online-boutique-frontend:v1.0.0
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `denied: requested access to the resource is denied` | Not logged into DockerHub | `docker login` |
| `manifest unknown` | Wrong tag or image does not exist | Verify tag name with `docker images` |
| Trivy scan fails in CI | No internet access for vulnerability DB | Use `trivy image --skip-db-update` or cache DB |

## Interview Questions

**Q1: Why not use `:latest` tag in production?**

`:latest` is non-deterministic. It makes rollbacks impossible, causes cache issues, and different environments might run different versions. Always use immutable semver tags like `v1.0.0`.

**Q2: How do you trace a running container back to its source code?**

Tag images with Git SHA during build: `aayushrai/online-boutique-frontend:v1.0.0-abc1234`. The Git SHA maps directly to a commit. Also use Docker labels: `LABEL git_sha="abc1234"`.

**Q3: What do you do if Trivy finds a CRITICAL vulnerability?**

Block the push. Update the base image or dependency to a fixed version. If no fix exists, document the risk, add compensating controls, and escalate to security team. Never silently push vulnerable images.