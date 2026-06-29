# Phase 21 — GitHub Actions: Build + Push Images

## Block: CI/CD

### What
Create a GitHub Actions workflow that automatically builds all 11 Docker images, scans them with Trivy, and pushes them to DockerHub on every push to main.

### Why
Manual builds are error-prone and slow. CI/CD ensures every code change produces tested, scanned, and versioned images. It enforces consistency and provides an audit trail of what was built when.

---

## Prerequisites

- Phase 20 complete (production Helm chart ready)
- GitHub repository created and pushed
- DockerHub account with access token
- GitHub Secrets configured (`DOCKER_USERNAME`, `DOCKER_PASSWORD`)

---

## Concept Overview

```
GitHub Actions Workflow:

Push to main ──► Trigger workflow ──► Build images ──► Trivy scan ──► Push to DockerHub
     │                │                   │               │              │
     │                │                   │               │              │
     │                └──► Runs on         └──► One job    └──► Fail on   └──► Tag with
     │                     ubuntu-latest      per service      CRITICAL    Git SHA
     │                     GitHub-hosted                                + semver
     │
     └──► Also triggers on pull_request (build + scan only, no push)
```

| Term | Description |
|------|-------------|
| **Workflow** | YAML file defining automated steps. |
| **Job** | A set of steps that run on the same runner. |
| **Runner** | A virtual machine (GitHub-hosted or self-hosted) that executes jobs. |
| **Step** | A single command or action. |
| **Action** | A reusable unit of automation (e.g., `docker/build-push-action`). |

---

## Basic Syntax / Commands

```bash
# Trigger the workflow manually
git push origin main

# View workflow runs
# Open: https://github.com/aayushrai/Production-Platform-Engineering/actions

# Check workflow logs
# Click on a run → Click on a job → Expand steps
```

---

## build-and-push.yml

```yaml
# .github/workflows/build-and-push.yml
name: Build and Push Docker Images

on:
  push:
    branches: [main]           # Trigger on push to main
    paths:                     # Only trigger if these files change
      - 'applications/**'
      - 'phases/phase-02-dockerfiles/**'
      - '.github/workflows/build-and-push.yml'
  pull_request:
    branches: [main]           # Trigger on PR to main (build only, no push)

env:
  REGISTRY: aayushrai           # DockerHub username
  IMAGE_PREFIX: online-boutique  # Image name prefix

jobs:
  # ================================================================
  # BUILD MATRIX — Build all 11 services in parallel
  # ================================================================
  build:
    runs-on: ubuntu-latest       # GitHub-hosted runner
    strategy:
      matrix:                    # Run one job per service in parallel
        service:
          - frontend
          - cartservice
          - productcatalogservice
          - currencyservice
          - paymentservice
          - shippingservice
          - emailservice
          - checkoutservice
          - recommendationservice
          - adservice
          - loadgenerator

    steps:
      # Step 1: Checkout source code
      - name: Checkout code
        uses: actions/checkout@v4   # Official GitHub action to clone repo

      # Step 2: Set up Docker Buildx (for multi-platform builds)
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3

      # Step 3: Log in to DockerHub
      - name: Login to DockerHub
        if: github.event_name != 'pull_request'  # Skip on PRs
        uses: docker/login-action@v3
        with:
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}

      # Step 4: Extract metadata (tags, labels)
      - name: Extract metadata
        id: meta
        uses: docker/metadata-action@v5
        with:
          images: ${{ env.REGISTRY }}/${{ env.IMAGE_PREFIX }}-${{ matrix.service }}
          tags: |
            type=semver,pattern={{version}}
            type=sha,prefix=v1.0.0-,suffix=,format=short

      # Step 5: Build image
      - name: Build image
        uses: docker/build-push-action@v5
        with:
          context: applications/online-boutique/upstream/src/${{ matrix.service }}
          file: phases/phase-02-dockerfiles/dockerfiles/${{ matrix.service }}/Dockerfile
          push: false                    # Do not push yet — scan first
          tags: ${{ steps.meta.outputs.tags }}
          labels: ${{ steps.meta.outputs.labels }}
          cache-from: type=gha           # GitHub Actions cache
          cache-to: type=gha,mode=max

      # Step 6: Scan with Trivy
      - name: Scan image with Trivy
        uses: aquasecurity/trivy-action@master
        with:
          image-ref: ${{ env.REGISTRY }}/${{ env.IMAGE_PREFIX }}-${{ matrix.service }}:v1.0.0-${{ github.sha }}
          format: sarif
          output: trivy-results.sarif
          severity: CRITICAL,HIGH

      # Step 7: Upload scan results to GitHub Security tab
      - name: Upload Trivy scan results
        uses: github/codeql-action/upload-sarif@v2
        if: always()                     # Run even if previous step failed
        with:
          sarif_file: trivy-results.sarif

      # Step 8: Push image (only on main branch, not PRs)
      - name: Push image
        if: github.event_name != 'pull_request'
        uses: docker/build-push-action@v5
        with:
          context: applications/online-boutique/upstream/src/${{ matrix.service }}
          file: phases/phase-02-dockerfiles/dockerfiles/${{ matrix.service }}/Dockerfile
          push: true
          tags: ${{ steps.meta.outputs.tags }}
          labels: ${{ steps.meta.outputs.labels }}
```

**Every section explained:**

- `on.push.branches: [main]` — Workflow triggers on every push to main branch.
- `on.push.paths` — Only trigger if files in these paths change. Prevents unnecessary builds.
- `strategy.matrix` — Runs 11 parallel jobs (one per service). Saves time.
- `actions/checkout@v4` — Clones the repository into the runner.
- `docker/setup-buildx-action@v3` — Enables advanced Docker features like multi-platform builds and layer caching.
- `docker/login-action@v3` — Authenticates with DockerHub using GitHub Secrets.
- `docker/metadata-action@v5` — Generates tags and labels automatically (semver, Git SHA, branch name).
- `docker/build-push-action@v5` — Builds and optionally pushes Docker images.
- `aquasecurity/trivy-action@master` — Scans the built image for vulnerabilities.
- `github/codeql-action/upload-sarif@v2` — Uploads scan results to GitHub Security tab.
- `cache-from: type=gha` — Uses GitHub Actions cache for Docker layers. Speeds up subsequent builds.

---

## Approach

1. Create `.github/workflows/` directory
2. Write `build-and-push.yml` with matrix strategy
3. Add DockerHub credentials as GitHub Secrets
4. Test with a pull request (should build but not push)
5. Merge PR and verify images pushed to DockerHub
6. Check GitHub Security tab for Trivy results
7. Document the CI pipeline

---

## Tools Used

| Tool | Purpose |
|------|---------|
| **GitHub Actions** | CI/CD platform |
| **Docker Buildx** | Advanced image building |
| **Trivy** | Vulnerability scanning |
| **GitHub Secrets** | Credential storage |

---

## Verify

```bash
# Workflow file exists
cat .github/workflows/build-and-push.yml | head -20

# GitHub Secrets configured
# Settings → Secrets and variables → Actions
# Expected: DOCKER_USERNAME, DOCKER_PASSWORD

# Workflow triggered on push
git push origin main
# Check: https://github.com/aayushrai/Production-Platform-Engineering/actions

# Images on DockerHub
open https://hub.docker.com/u/aayushrai
# Expected: online-boutique-* images with v1.0.0-<sha> tags

# Security tab shows scan results
# Open: https://github.com/aayushrai/Production-Platform-Engineering/security/code-scanning
```

---

## Common Errors & Fixes

| Error | Cause | Fix |
|-------|-------|-----|
| `denied: requested access` | Wrong DockerHub credentials | Verify secrets. Use access token, not password |
| `buildx not found` | Buildx not set up | Add `docker/setup-buildx-action@v3` step |
| Trivy scan fails | Image not built before scan | Ensure build step outputs image with expected tag |
| Matrix job fails for one service | That service's Dockerfile is broken | Check logs for specific service. Fix Dockerfile |

---

## Interview Questions

### Q1: Why use a matrix strategy instead of one job with 11 sequential build steps?

Matrix runs jobs in parallel. 11 services build simultaneously, reducing total time from ~30 minutes to ~3 minutes. Sequential builds are simpler but much slower. In production, parallelization is essential for fast feedback. The trade-off: each matrix job uses a separate runner, consuming more GitHub Actions minutes.

### Q2: Why scan images BEFORE pushing to the registry?

If you push first and scan later, a vulnerable image is already in the registry. Someone might pull and deploy it before the scan completes. Scanning before push ensures only clean images reach the registry. If the scan fails, the push step is skipped, preventing vulnerable images from being available.

### Q3: What is the difference between GitHub Secrets and GitHub Variables?

Secrets are encrypted and masked in logs (e.g., passwords, API keys). Variables are plain text and visible in logs (e.g., registry URL, image prefix). Use Secrets for credentials. Use Variables for non-sensitive configuration. Both are accessed via `${{ secrets.NAME }}` and `${{ vars.NAME }}` in workflows.
