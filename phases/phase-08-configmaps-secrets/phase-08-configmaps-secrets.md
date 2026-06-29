# Phase 8 — ConfigMaps + Secrets

**Block:** Kubernetes

## What

Externalize configuration from container images using ConfigMaps (non-sensitive) and Secrets (sensitive), and inject them into pods as environment variables or mounted files.

## Why

Hardcoding configuration in Docker images means rebuilding the image for every environment change. ConfigMaps and Secrets let you change configuration without rebuilding images. They also enable the same image to run in dev, staging, and production with different configs.

## Prerequisites

- Phase 7 complete (Services working)
- Understanding of environment variables and files

## Concept Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     Configuration Flow                      │
│                                                             │
│   ConfigMap/Secret ──► Pod ──► Container                    │
│        │                    │                               │
│        │                    ├──► Env Var: $(DATABASE_URL)   │
│        │                    └──► File: /etc/config/app.yaml │
│        │                                                    │
│   Immutable at runtime.                                     │
│   Changing ConfigMap requires pod restart to take effect.   │
└─────────────────────────────────────────────────────────────┘
```

- **ConfigMap** — Non-sensitive data: URLs, feature flags, config files
- **Secret** — Sensitive data: passwords, API keys, TLS certificates (base64 encoded, not encrypted by default)

**Injection methods:**

- **Environment variables** — Easy, but limited to string values
- **Volume mounts** — Files appear in container filesystem. Good for config files
- **Command-line arguments** — Passed to container entrypoint

## Basic Syntax / Commands

```bash
# Create ConfigMap from literal values
kubectl create configmap app-config \
  --from-literal=ENV=production \
  --from-literal=LOG_LEVEL=info

# Create ConfigMap from file
kubectl create configmap nginx-config \
  --from-file=nginx.conf

# Create Secret from literal
kubectl create secret generic db-credentials \
  --from-literal=username=admin \
  --from-literal=password=secret123

# Create Secret from files
kubectl create secret tls tls-cert \
  --cert=tls.crt --key=tls.key

# List ConfigMaps and Secrets
kubectl get configmaps
kubectl get secrets

# View ConfigMap contents
kubectl get configmap app-config -o yaml

# View Secret contents (base64 decoded)
kubectl get secret db-credentials -o jsonpath='{.data.password}' | base64 -d
```

### configmap.yaml

```yaml
# configmap.yaml — Non-sensitive configuration
apiVersion: v1
kind: ConfigMap
metadata:
  name: online-boutique-config    # Name referenced by pods
  namespace: default              # Namespace (default if omitted)
data:                             # Key-value pairs
  # Environment variables
  PRODUCT_CATALOG_SERVICE_ADDR: "productcatalogservice:3550"
  CURRENCY_SERVICE_ADDR: "currencyservice:7000"
  CART_SERVICE_ADDR: "cartservice:7070"
  RECOMMENDATION_SERVICE_ADDR: "recommendationservice:8080"
  SHIPPING_SERVICE_ADDR: "shippingservice:50051"
  CHECKOUT_SERVICE_ADDR: "checkoutservice:5050"
  AD_SERVICE_ADDR: "adservice:9555"
  # Feature flags
  ENABLE_PROFILER: "0"
  DISABLE_TRACING: "1"
```

**Every field explained:**

- `data` — Plain text key-value pairs. Values can be multi-line strings
- Keys become environment variable names or file names when mounted
- ConfigMaps have a 1MB size limit
- Changes to ConfigMap do NOT automatically restart pods. Pods must be restarted to pick up new values

### secret.yaml

```yaml
# secret.yaml — Sensitive data (base64 encoded)
apiVersion: v1
kind: Secret
metadata:
  name: redis-credentials
type: Opaque                    # Generic secret type
stringData:                     # Plain text (Kubernetes encodes to base64)
  redis-password: "changeme"
  # Use `data` if you already have base64:
  # data:
  #   redis-password: Y2hhbmdlbWU=   # base64 of "changeme"
```

**Important:**

- `stringData` — You provide plain text. Kubernetes base64-encodes it.
- `data` — You provide base64-encoded text.
- Secrets are base64-encoded, NOT encrypted. Anyone with API access can read them.
- For real encryption, use: Sealed Secrets, Vault, or cloud KMS.

### Using ConfigMap in a Pod (Environment Variables)

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: frontend-pod
spec:
  containers:
    - name: frontend
      image: aayushrai/online-boutique-frontend:v1.0.0
      envFrom:                    # Inject ALL key-value pairs as env vars
        - configMapRef:
            name: online-boutique-config
      env:                        # Or inject specific keys
        - name: PORT
          value: "8080"
        - name: REDIS_ADDR
          valueFrom:              # Reference another ConfigMap key
            configMapKeyRef:
              name: redis-config
              key: redis-host
```

**Every field explained:**

- `envFrom` — Injects ALL keys from ConfigMap as environment variables. Key name = env var name
- `env` — Injects specific environment variables. More control over naming
- `valueFrom.configMapKeyRef` — References a specific key from a ConfigMap
- `valueFrom.secretKeyRef` — Same but for Secrets (sensitive data)

### Using ConfigMap in a Pod (Volume Mount)

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx-configured
spec:
  containers:
    - name: nginx
      image: nginx:1.25
      volumeMounts:
        - name: config-vol
          mountPath: /etc/nginx/conf.d   # Files appear here
  volumes:
    - name: config-vol
      configMap:
        name: nginx-config              # ConfigMap to mount
        items:                          # Optional: mount specific keys
          - key: nginx.conf
            path: default.conf          # File name in mountPath
```

**Volume mount explained:**

- Each key in ConfigMap becomes a file in `mountPath`
- File content = ConfigMap value
- Changes to ConfigMap are reflected in mounted files (without pod restart)
- But the application must watch for file changes to use them

## Approach

1. Create ConfigMap with all service addresses
2. Create Secret with Redis password
3. Update frontend Deployment to use ConfigMap env vars
4. Verify env vars inside pod: `kubectl exec <pod> -- env | grep SERVICE`
5. Create a ConfigMap with nginx config, mount as volume
6. Verify file exists: `kubectl exec <pod> -- cat /etc/nginx/conf.d/default.conf`
7. Clean up

## Tools Used

- kubectl — ConfigMap/Secret management
- base64 — encode/decode secrets

## Verify

```bash
# ConfigMap created
kubectl get configmap online-boutique-config -o yaml

# Secret created (values are base64)
kubectl get secret redis-credentials -o yaml

# Env vars injected
kubectl exec deployment/frontend -- env | grep SERVICE_ADDR
# Expected: All service addresses listed

# Mounted file exists
kubectl exec deployment/nginx-configured -- ls /etc/nginx/conf.d/
# Expected: default.conf
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| Env var not set in pod | ConfigMap key name mismatch | Check key name in ConfigMap vs `configMapKeyRef.key` |
| Permission denied on mounted secret | Default permissions are 0644 | Add `defaultMode: 0400` in volume spec |
| Secret value shows as empty | Used `data` but forgot base64 encoding | Use `stringData` for plain text, or properly base64-encode |

## Interview Questions

**Q1: What is the difference between ConfigMap and Secret?**

ConfigMap stores non-sensitive configuration (URLs, feature flags). Secret stores sensitive data (passwords, keys). Both are key-value stores. The only technical difference: Secrets are base64-encoded and have a smaller size limit (1MB vs 1MB, but etcd has a 1MB limit for all objects). For real security, use external secret management (Vault, Sealed Secrets) because base64 is not encryption.

**Q2: How do you update a ConfigMap without restarting pods?**

If mounted as a volume, changes are reflected in files automatically (kubelet syncs every ~1 minute). But the application must watch the file for changes. If injected as environment variables, you MUST restart pods because env vars are set at container startup and cannot change. For zero-downtime updates, use a rolling restart: `kubectl rollout restart deployment/<name>`.

**Q3: Why is base64 not encryption?**

Base64 is an encoding scheme, not encryption. It transforms data to ASCII-safe characters but is trivially reversible (`echo "Y2hhbmdlbWU=" | base64 -d`). Anyone with `kubectl get secret` access can read secrets. For encryption at rest, enable etcd encryption. For encryption in transit, use TLS. For secret management, use HashiCorp Vault or cloud KMS.