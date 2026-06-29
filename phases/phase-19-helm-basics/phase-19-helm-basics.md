# Phase 19 — Helm Basics

## Block: Packaging

### What
Learn Helm fundamentals: charts, templates, values files, releases, and hooks. Package a simple application and install it on Minikube.

### Why
Raw Kubernetes YAML does not scale. For 11 microservices with dev/staging/prod environments, you would maintain 33+ nearly identical YAML files. Helm templates let you define one chart and customize it per environment via values files.

---

## Prerequisites

- Phase 18 complete (AlertManager configured)
- Helm installed
- Understanding of Go templates (basic)

---

## Concept Overview

```
Helm Chart Structure:

online-boutique/
├── Chart.yaml          # Chart metadata (name, version, dependencies)
├── values.yaml         # Default configuration values
├── values-staging.yaml # Staging overrides
├── values-prod.yaml    # Production overrides
└── templates/
    ├── _helpers.tpl    # Named template definitions (reusable snippets)
    ├── deployment.yaml # Template for Deployment resources
    ├── service.yaml    # Template for Service resources
    ├── ingress.yaml    # Template for Ingress resources
    └── NOTES.txt       # Post-install instructions
```

| Term | Description |
|------|-------------|
| **Chart** | A package of Kubernetes resources (like a `.deb` or `.rpm`). |
| **Template** | A YAML file with Go template syntax (`{{ .Values.replicaCount }}`). |
| **Values** | Configuration injected into templates at install time. |
| **Release** | An installed instance of a chart (e.g., `online-boutique-v1`). |
| **Hook** | A resource that runs at specific lifecycle events (`pre-install`, `post-upgrade`). |

---

## Basic Syntax / Commands

```bash
# Create a new chart
helm create online-boutique

# Lint a chart (check for errors)
helm lint ./online-boutique

# Dry-run install (render templates without applying)
helm install boutique ./online-boutique --dry-run --debug

# Install a chart
helm install boutique ./online-boutique -n online-boutique --create-namespace

# Upgrade a release
helm upgrade boutique ./online-boutique -n online-boutique

# List releases
helm list -n online-boutique

# Uninstall a release
helm uninstall boutique -n online-boutique

# Template rendering (see generated YAML)
helm template boutique ./online-boutique
```

---

## Chart.yaml

```yaml
# Chart.yaml — Chart metadata
apiVersion: v2              # Helm 3 uses v2 (v1 is Helm 2)
name: online-boutique       # Chart name
description: A Helm chart for the Online Boutique microservices application
type: application           # application (app) or library (shared templates)
version: 1.0.0              # Chart version (follows semver)
appVersion: "1.0.0"         # Application version (informational)
dependencies:               # Subcharts this chart depends on
  - name: postgresql
    version: 12.x.x
    repository: https://charts.bitnami.com/bitnami
    condition: postgresql.enabled
  - name: redis
    version: 17.x.x
    repository: https://charts.bitnami.com/bitnami
    condition: redis.enabled
```

**Every field explained:**

- `apiVersion: v2` — Helm 3 chart format. `v1` is deprecated.
- `type: application` — This chart deploys an application. `library` charts contain reusable templates but do not deploy resources directly.
- `version` — Chart version. Independent of app version. Updated when chart templates change.
- `appVersion` — The application version being deployed. Informational only.
- `dependencies` — Subcharts to install automatically. Helm downloads and installs them when you run `helm dependency update`.

---

## values.yaml

```yaml
# values.yaml — Default configuration values
replicaCount: 2             # Number of pod replicas

image:
  repository: aayushrai/online-boutique-frontend  # Image registry/repo
  tag: "v1.0.0"                                    # Image tag
  pullPolicy: IfNotPresent                         # Pull only if not cached

service:
  type: ClusterIP       # Service type
  port: 80              # Service port
  targetPort: 8080      # Container port

ingress:
  enabled: true
  className: nginx
  hosts:
    - host: online-boutique.local
      paths:
        - path: /
          pathType: Prefix

resources:
  requests:
    cpu: 100m
    memory: 128Mi
  limits:
    cpu: 200m
    memory: 256Mi

autoscaling:
  enabled: true
  minReplicas: 2
  maxReplicas: 10
  targetCPUUtilizationPercentage: 70
```

**Every field explained:**

- `replicaCount` — Default number of replicas. Can be overridden per environment.
- `image.pullPolicy: IfNotPresent` — Only pull if image is not already cached on node. Use `Always` for `latest` tag (not recommended).
- Values are hierarchical. Accessed in templates as `{{ .Values.replicaCount }}`, `{{ .Values.image.repository }}`.

---

## deployment.yaml (Template)

```yaml
# templates/deployment.yaml — Templated Deployment
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "online-boutique.fullname" . }}-frontend
  labels:
    {{- include "online-boutique.labels" . | nindent 4 }}
    app: frontend
spec:
  replicas: {{ .Values.replicaCount }}    # Injected from values.yaml
  selector:
    matchLabels:
      app: frontend
  template:
    metadata:
      labels:
        app: frontend
    spec:
      containers:
        - name: frontend
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          ports:
            - containerPort: 8080
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
```

**Template syntax explained:**

- `{{ .Values.replicaCount }}` — Inject value from `values.yaml`.
- `{{ include "online-boutique.fullname" . }}` — Call named template defined in `_helpers.tpl`. Generates a consistent resource name.
- `{{- ... }}` — The `-` trims whitespace before/after the template action.
- `{{ toYaml .Values.resources | nindent 12 }}` — Convert values object to YAML with 12-space indentation. Useful for nested objects like `resources`.

---

## _helpers.tpl

```yaml
{{/* _helpers.tpl — Reusable template snippets */}}

{{/* Generate chart fullname */}}
{{- define "online-boutique.fullname" -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/* Generate standard labels */}}
{{- define "online-boutique.labels" -}}
helm.sh/chart: {{ include "online-boutique.chart" . }}
{{ include "online-boutique.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}
```

---

## Approach

1. Create a new Helm chart: `helm create online-boutique`
2. Clean up default templates (nginx examples)
3. Define `Chart.yaml` with metadata
4. Define `values.yaml` with defaults
5. Write templates for Deployment, Service, Ingress
6. Write `_helpers.tpl` for reusable names and labels
7. Test with `helm template` and `helm lint`
8. Install on Minikube with `helm install`
9. Verify resources created correctly
10. Create `values-staging.yaml` and `values-prod.yaml` overrides

---

## Tools Used

| Tool | Purpose |
|------|---------|
| **Helm** | Package manager |
| `helm create` | Scaffold new chart |
| `helm template` | Render without installing |
| `helm lint` | Validate chart |

---

## Verify

```bash
# Chart lint passes
helm lint ./phases/phase-19-helm-basics/charts/online-boutique
# Expected: 0 chart(s) failed

# Template renders correctly
helm template test ./phases/phase-19-helm-basics/charts/online-boutique | head -50
# Expected: Valid Kubernetes YAML with values injected

# Install succeeds
helm install boutique ./phases/phase-19-helm-basics/charts/online-boutique -n online-boutique --create-namespace
# Expected: Release "boutique" installed

# Resources created
kubectl get all -n online-boutique
# Expected: Deployment, Service, Ingress created
```

---

## Common Errors & Fixes

| Error | Cause | Fix |
|-------|-------|-----|
| `parse error in template` | Invalid Go template syntax | Check `{{ }}` syntax. Use `helm template --debug` to see exact line |
| `nil pointer evaluating` | Value not defined in `values.yaml` | Add default value to `values.yaml` or use `{{ .Values.foo \| default "bar" }}` |
| `chart metadata is missing` | `Chart.yaml` malformed | Verify `apiVersion: v2`, `name`, and `version` fields exist |
| Upgrade fails | Immutable field changed | Some fields (like label selectors) cannot be changed. Delete and reinstall |

---

## Interview Questions

### Q1: What is the difference between Helm and kubectl?

`kubectl` applies raw YAML files directly to the cluster. Helm is a package manager that templates YAML, versions releases, and manages upgrades/rollbacks. Use `kubectl` for one-off debugging and learning. Use Helm for production deployments where you need templating, environment-specific configs, and release management.

### Q2: What is a Helm release?

A release is an installed instance of a chart. You can install the same chart multiple times with different release names (e.g., `boutique-staging` and `boutique-prod`). Each release tracks its own revision history, allowing rollbacks. Helm stores release metadata in Secrets or ConfigMaps in the cluster.

### Q3: When would you use a Helm hook?

Hooks run Kubernetes jobs at specific lifecycle events:

- `pre-install` — before resources created (e.g., database migration)
- `post-install` — after resources ready (e.g., smoke test)
- `pre-upgrade` — backup before update
- `post-upgrade` — verify after update
- `pre-delete` — cleanup
- `post-delete` — final cleanup

Use hooks for one-time tasks that must happen at specific points in the deployment lifecycle.