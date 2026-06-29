# Phase 20 — Helm Advanced (Production Chart)

## Block: Packaging

### What
Build a production-grade Helm chart with subcharts, library charts, conditional resources, validation hooks, and multi-environment values files.

### Why
A basic Helm chart works for simple apps. Production requires: dependency management (PostgreSQL, Redis as subcharts), conditional resources (disable monitoring in dev), input validation (fail fast on bad values), and environment-specific configs (staging vs prod).

---

## Prerequisites

- Phase 19 complete (basic Helm chart working)
- Understanding of Go templates, conditionals, and loops

---

## Concept Overview

```
Production Helm Chart Structure:

online-boutique/
├── Chart.yaml              # Dependencies: postgresql, redis, rabbitmq
├── values.yaml             # Dev defaults (minimal resources)
├── values-staging.yaml     # Staging overrides
├── values-prod.yaml        # Production overrides
├── charts/                 # Downloaded subcharts
│   ├── postgresql-12.x.x.tgz
│   └── redis-17.x.x.tgz
├── templates/
│   ├── _helpers.tpl        # Reusable templates
│   ├── _validations.tpl    # Input validation
│   ├── deployment.yaml     # Conditional per service
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── configmap.yaml
│   ├── secret.yaml
│   ├── hpa.yaml            # Only if autoscaling.enabled
│   ├── networkpolicy.yaml  # Only if networkPolicy.enabled
│   └── tests/
│       └── test-connection.yaml  # Helm test hook
└── crds/                   # Custom Resource Definitions
```

---

## Basic Syntax / Commands

```bash
# Download dependencies
helm dependency update ./online-boutique

# Build dependency tarball
helm dependency build ./online-boutique

# Package chart for distribution
helm package ./online-boutique

# Install with specific values file
helm install boutique ./online-boutique -f values-prod.yaml

# Upgrade with atomic rollback on failure
helm upgrade boutique ./online-boutique -f values-prod.yaml --atomic

# Test release (runs test hooks)
helm test boutique -n online-boutique

# Rollback to previous revision
helm rollback boutique 1 -n online-boutique
```

---

## values-prod.yaml

```yaml
# values-prod.yaml — Production overrides
replicaCount: 3

image:
  tag: "v1.0.0"
  pullPolicy: IfNotPresent

resources:
  requests:
    cpu: 200m
    memory: 256Mi
  limits:
    cpu: 500m
    memory: 512Mi

autoscaling:
  enabled: true
  minReplicas: 3
  maxReplicas: 20
  targetCPUUtilizationPercentage: 70

networkPolicy:
  enabled: true

ingress:
  enabled: true
  tls:
    enabled: true
    secretName: boutique-tls-prod

postgresql:
  enabled: true
  auth:
    username: boutique
    database: boutique
  primary:
    persistence:
      enabled: true
      size: 10Gi

redis:
  enabled: true
  architecture: standalone
  auth:
    enabled: true
    password: "change-me-in-secret"

monitoring:
  enabled: true
  serviceMonitor:
    enabled: true
```

**Key differences from dev:**

- Higher replica counts (3 vs 1)
- More resources per pod
- Autoscaling enabled
- Network policies enabled
- TLS on Ingress
- Persistent storage for databases
- Monitoring enabled

---

## Conditional Template Example

```yaml
# templates/hpa.yaml — Only created if autoscaling.enabled
{{- if .Values.autoscaling.enabled }}    # Conditional: only render if true
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: {{ include "online-boutique.fullname" . }}-frontend
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: {{ include "online-boutique.fullname" . }}-frontend
  minReplicas: {{ .Values.autoscaling.minReplicas }}
  maxReplicas: {{ .Values.autoscaling.maxReplicas }}
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: {{ .Values.autoscaling.targetCPUUtilizationPercentage }}
{{- end }}
```

---

## Validation Template

```yaml
# templates/_validations.tpl
{{- define "online-boutique.validateValues" -}}
{{- if gt .Values.autoscaling.minReplicas .Values.autoscaling.maxReplicas -}}
  {{- fail "autoscaling.minReplicas cannot be greater than maxReplicas" -}}
{{- end -}}
{{- if and .Values.ingress.tls.enabled (not .Values.ingress.tls.secretName) -}}
  {{- fail "ingress.tls.secretName is required when TLS is enabled" -}}
{{- end -}}
{{- end -}}
```

**Validation explained:**

- `{{ fail "message" }}` — Stops `helm install`/`upgrade` and prints error.
- Place validation in `_validations.tpl` and call it from `_helpers.tpl` or top of templates.
- Fail fast prevents misconfigurations from reaching the cluster.

---

## Approach

1. Add PostgreSQL and Redis as Helm dependencies in `Chart.yaml`
2. Run `helm dependency update` to download subcharts
3. Create conditional templates (HPA, NetworkPolicy, Ingress TLS)
4. Create validation templates for input checking
5. Create `values-staging.yaml` with medium resources
6. Create `values-prod.yaml` with high resources and all features
7. Add Helm test hooks for smoke testing
8. Package chart with `helm package`
9. Install in staging, verify, then promote to prod
10. Document upgrade and rollback procedures

---

## Tools Used

| Tool | Purpose |
|------|---------|
| **Helm** | Advanced templating and packaging |
| `helm dependency` | Subchart management |
| `helm test` | Smoke testing |
| `helm rollback` | Release recovery |

---

## Verify

```bash
# Dependencies downloaded
ls phases/phase-20-helm-advanced/charts/online-boutique/charts/
# Expected: postgresql-*.tgz, redis-*.tgz

# Validation catches bad values
helm template test ./online-boutique -f bad-values.yaml
# Expected: Error: execution error at ...

# Prod install works
helm install boutique-prod ./online-boutique -f values-prod.yaml -n production --create-namespace
# Expected: All resources created

# Test passes
helm test boutique-prod -n production
# Expected: Test pod completes successfully
```

---

## Common Errors & Fixes

| Error | Cause | Fix |
|-------|-------|-----|
| `dependency build error` | Chart repo not added | `helm repo add bitnami https://charts.bitnami.com/bitnami` |
| `template loop` | Recursive template call | Check `_helpers.tpl` for circular references |
| `too long name` | Generated name exceeds 63 chars | Use `trunc 63` in template. Shorten release name |
| Subchart values not applied | Wrong values path | Use `postgresql.auth.username` not just `auth.username` |

---

## Interview Questions

### Q1: What is the difference between a subchart and a library chart?

A subchart is a standalone chart included as a dependency. It deploys its own resources (e.g., PostgreSQL chart deploys a StatefulSet). A library chart contains reusable template snippets but does not deploy resources. It is included via dependencies with `type: library`. Use subcharts for external services you need. Use library charts for shared template patterns across your organization's charts.

### Q2: How do you handle secrets in Helm charts?

Never put secrets in `values.yaml` or templates. Options:

1. Use `helm-secrets` plugin with Mozilla SOPS or AWS KMS to encrypt values files.
2. Use external secret management (HashiCorp Vault, AWS Secrets Manager) and reference secrets via init containers or CSI drivers.
3. Create Secrets manually with `kubectl create secret` and reference them in chart templates.

The chart should reference Secret names, not contain secret values.

### Q3: What is `helm upgrade --atomic` and when do you use it?

`--atomic` automatically rolls back to the previous release if the upgrade fails. It waits for all resources to become ready (pods running, jobs completed). If any resource fails, Helm rolls everything back. Use this in CI/CD pipelines to prevent broken deployments from staying in the cluster. Without `--atomic`, a failed upgrade leaves the cluster in a partially updated state.