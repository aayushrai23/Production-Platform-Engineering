# Phase 22 — GitHub Actions: Deploy to Minikube

## Block: CI/CD

### What
Create a GitHub Actions workflow that deploys the Online Boutique application to Minikube (or a remote Kubernetes cluster) using kubectl and Helm, with environment-specific values files.

### Why
Building images is half the CI/CD story. The other half is deploying them. A deployment pipeline ensures every merged PR automatically updates the running application, with rollback capability if something breaks.

---

## Prerequisites

- Phase 21 complete (build + push workflow working)
- Helm chart packaged and tested
- Minikube accessible from CI (or remote cluster with kubeconfig)
- GitHub Secrets configured (`KUBECONFIG` for remote cluster)

---

## Concept Overview

```
Deployment Pipeline:

Push to main ──► Build images ──► Push to registry ──► Deploy to Minikube
     │                │                   │                    │
     │                │                   │                    ├──► Helm upgrade
     │                │                   │                    │     with values.yaml
     │                │                   │                    ├──► kubectl rollout status
     │                │                   │                    └──► Verify with smoke test
```

| Approach | Description |
|----------|-------------|
| **Push-based** (this phase) | CI pipeline pushes changes to cluster. Simple, direct. |
| **GitOps** (ArgoCD/Flux) | Cluster pulls changes from git. More robust, self-healing. |

---

## Basic Syntax / Commands

```bash
# Trigger deployment manually
git push origin main

# View deployment status
kubectl get pods -n online-boutique

# Rollback if needed
helm rollback boutique 1 -n online-boutique
```

---

## deploy.yml

```yaml
# .github/workflows/deploy.yml
name: Deploy to Kubernetes

on:
  workflow_run:                     # Trigger after build workflow succeeds
    workflows: ["Build and Push Docker Images"]
    types: [completed]
    branches: [main]
  workflow_dispatch:                # Manual trigger button

env:
  HELM_RELEASE: boutique
  HELM_CHART: ./phases/phase-20-helm-advanced/charts/online-boutique
  NAMESPACE: online-boutique

jobs:
  deploy:
    runs-on: ubuntu-latest
    if: ${{ github.event.workflow_run.conclusion == 'success' }}  # Only if build succeeded

    steps:
      # Step 1: Checkout code
      - name: Checkout code
        uses: actions/checkout@v4

      # Step 2: Set up kubectl
      - name: Set up kubectl
        uses: azure/setup-kubectl@v3
        with:
          version: v1.30.0

      # Step 3: Set up Helm
      - name: Set up Helm
        uses: azure/setup-helm@v4
        with:
          version: v3.15.0

      # Step 4: Configure kubeconfig (for remote cluster)
      # For Minikube local: skip this, use port-forward or SSH
      - name: Configure kubeconfig
        run: |
          echo "${{ secrets.KUBECONFIG }}" | base64 -d > kubeconfig
          export KUBECONFIG=kubeconfig

      # Step 5: Update Helm dependencies
      - name: Update Helm dependencies
        run: helm dependency update ${{ env.HELM_CHART }}

      # Step 6: Deploy with Helm
      - name: Deploy with Helm
        run: |
          helm upgrade --install ${{ env.HELM_RELEASE }} ${{ env.HELM_CHART }} \
            --namespace ${{ env.NAMESPACE }} \
            --create-namespace \
            --values ${{ env.HELM_CHART }}/values.yaml \
            --set image.tag=v1.0.0-${{ github.sha }} \
            --atomic \
            --timeout 5m \
            --wait

      # Step 7: Verify deployment
      - name: Verify deployment
        run: |
          kubectl rollout status deployment/frontend -n ${{ env.NAMESPACE }} --timeout=2m
          kubectl get pods -n ${{ env.NAMESPACE }}

      # Step 8: Smoke test
      - name: Smoke test
        run: |
          kubectl port-forward svc/frontend 8080:80 -n ${{ env.NAMESPACE }} &
          sleep 5
          curl -f http://localhost:8080 || exit 1
```

**Every section explained:**

- `workflow_run` — Triggers this workflow after the build workflow completes. Ensures images exist before deploying.
- `workflow_dispatch` — Adds a "Run workflow" button in GitHub UI for manual deployments.
- `if: github.event.workflow_run.conclusion == 'success'` — Only deploy if build succeeded. Prevents deploying broken images.
- `azure/setup-kubectl@v3` — Installs kubectl CLI on the runner.
- `azure/setup-helm@v4` — Installs Helm CLI on the runner.
- `helm dependency update` — Downloads subcharts (PostgreSQL, Redis) before installing.
- `helm upgrade --install` — Upgrades if release exists, installs if not. Idempotent.
- `--atomic` — Automatically rolls back if deployment fails.
- `--set image.tag=v1.0.0-${{ github.sha }}` — Overrides image tag with the Git SHA from the build.
- `kubectl rollout status` — Waits for deployment to be ready before proceeding.
- Smoke test — Verifies the app responds to HTTP requests after deployment.

---

## Approach

1. Create `.github/workflows/deploy.yml`
2. Configure kubeconfig secret (for remote cluster) or set up Minikube in CI
3. Test deployment manually with `workflow_dispatch`
4. Verify pods are running and app is accessible
5. Test rollback: deploy bad image, verify atomic rollback
6. Document deployment and rollback procedures

---

## Tools Used

| Tool | Purpose |
|------|---------|
| **GitHub Actions** | Deployment automation |
| **Helm** | Package deployment |
| **kubectl** | Resource verification |
| **curl** | Smoke testing |

---

## Verify

```bash
# Workflow file exists
cat .github/workflows/deploy.yml | head -20

# Deployment triggered
# Check: https://github.com/aayushrai/Production-Platform-Engineering/actions

# App running on Minikube
kubectl get pods -n online-boutique
# Expected: All pods Running

# Helm release exists
helm list -n online-boutique
# Expected: boutique = deployed

# Smoke test passes
curl http://online-boutique.local
# Expected: Website loads
```

---

## Common Errors & Fixes

| Error | Cause | Fix |
|-------|-------|-----|
| `connection refused to cluster` | Wrong kubeconfig | Verify `KUBECONFIG` secret. Test locally first |
| `release not found` | Wrong release name | Check `helm list -n online-boutique` |
| Rollout timeout | Pods not starting | Check `kubectl describe pod`. Fix image pull or resource issues |
| Smoke test fails | App not ready | Increase sleep time or add readiness probe check |

---

## Interview Questions

### Q1: What is the difference between push-based and GitOps deployment?

Push-based (this phase): CI pipeline pushes changes to the cluster. Simple, works everywhere. GitOps (ArgoCD/Flux): A controller in the cluster watches a git repo and pulls changes. Self-healing (reverts manual changes), audit trail in git, and works without CI access to cluster. The trade-off: GitOps requires additional infrastructure. Push-based is simpler for learning and small teams.

### Q2: Why use `helm upgrade --atomic` in CI/CD?

If the upgrade fails (pods crash, readiness probes fail), Helm automatically rolls back to the previous working version. This prevents broken deployments from staying in production. Without `--atomic`, a failed upgrade leaves the cluster in a partially broken state, requiring manual intervention. In CI/CD, you want automatic recovery, not manual fixes at 3 AM.

### Q3: How do you handle secrets in CI/CD pipelines?

Never hardcode secrets in workflow files. Use GitHub Secrets (encrypted, masked in logs). For Kubernetes, use Sealed Secrets or external secret operators (External Secrets Operator with Vault/AWS Secrets Manager). The CI pipeline should reference Secret names, not contain secret values. Rotate secrets regularly and audit access.