# Phase 12 — RBAC + Security

**Block:** Production

## What

Implement Role-Based Access Control (RBAC) with ServiceAccounts, Roles, and RoleBindings. Apply Pod Security Standards to enforce non-root containers, read-only root filesystems, and dropped capabilities.

## Why

In production, not every pod needs to access every resource. RBAC enforces least privilege — a frontend pod should not be able to read Secrets. Pod Security Standards prevent container escapes and privilege escalation attacks.

## Prerequisites

- Phase 11 complete (full app running)
- Understanding of Linux users, groups, and permissions

## Concept Overview

```
┌─────────────────────────────────────────────────────────────┐
│                      RBAC Flow                              │
│                                                             │
│   User/Pod ──► ServiceAccount ──► Role ──► Permission       │
│     │                │              │                       │
│     │                │              ├──► get pods           │
│     │                │              ├──► create deployments │
│     │                │              └──► delete services    │
│     │                │                                      │
│     │                └──► Identity in the cluster           │
│     │                                                       │
│     └──► Can be a human (kubectl) or a pod (in-cluster API) │
│                                                             │
│   RoleBinding: attaches Role to ServiceAccount              │
│   ClusterRole: applies across all namespaces                │
│   ClusterRoleBinding: attaches ClusterRole globally         │
└─────────────────────────────────────────────────────────────┘
```

- **ServiceAccount** — Identity for pods. Every pod runs as a ServiceAccount.
- **Role** — Defines permissions within ONE namespace.
- **ClusterRole** — Defines permissions across ALL namespaces.
- **RoleBinding** — Attaches a Role to a ServiceAccount (one namespace).
- **ClusterRoleBinding** — Attaches a ClusterRole to a ServiceAccount (global).

## Basic Syntax / Commands

```bash
# List ServiceAccounts
kubectl get serviceaccounts

# Create a ServiceAccount
kubectl create serviceaccount frontend-sa

# Create a Role
kubectl apply -f role.yaml

# Create a RoleBinding
kubectl apply -f rolebinding.yaml

# Check what a ServiceAccount can do
kubectl auth can-i get pods --as=system:serviceaccount:default:frontend-sa

# View RBAC resources
kubectl get roles
kubectl get rolebindings
kubectl get clusterroles
```

### serviceaccount.yaml

```yaml
# serviceaccount.yaml — Identity for a pod
apiVersion: v1
kind: ServiceAccount
metadata:
  name: frontend-sa        # Name referenced by pods
  namespace: online-boutique  # Scoped to this namespace
automountServiceAccountToken: false  # Do not mount API token unless needed
```

**Every field explained:**

- `automountServiceAccountToken: false` — Prevents Kubernetes from automatically mounting the API token into the pod. Only set to `true` if the pod actually needs to talk to the Kubernetes API. Most application pods do not.

### role.yaml

```yaml
# role.yaml — Permissions within one namespace
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader           # Role name
  namespace: online-boutique  # Only applies in this namespace
rules:                       # List of permissions
  - apiGroups: [""]          # "" = core API group (pods, services, etc.)
    resources: ["pods"]        # Resource type
    verbs: ["get", "list"]   # Allowed actions: get, list, watch
  - apiGroups: ["apps"]
    resources: ["deployments"]
    verbs: ["get", "list"]
```

**Every field explained:**

- `rules` — Array of permission rules. Each rule grants access to specific resources.
- `apiGroups` — API group for the resource. `""` = core (v1). `"apps"` = apps/v1 (Deployments, StatefulSets).
- `resources` — Kubernetes resource names (pods, services, deployments, secrets).
- `verbs` — Actions allowed on those resources (get, list, watch, create, update, delete).

### rolebinding.yaml

```yaml
# rolebinding.yaml — Attach Role to ServiceAccount
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: frontend-pod-reader   # Binding name
  namespace: online-boutique     # Same namespace as Role
subjects:                        # Who gets the permissions
  - kind: ServiceAccount
    name: frontend-sa           # The ServiceAccount
    namespace: online-boutique   # Where the SA lives
roleRef:                         # What permissions to grant
  kind: Role
  name: pod-reader              # The Role defined above
  apiGroup: rbac.authorization.k8s.io
```

**Every field explained:**

- `subjects` — Who gets the permissions. Can be ServiceAccount, User, or Group.
- `roleRef` — Which Role/ClusterRole to attach. Must use `apiGroup: rbac.authorization.k8s.io`.

### Pod Security Context

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secure-pod
spec:
  serviceAccountName: frontend-sa   # Run as this ServiceAccount
  securityContext:                  # Pod-level security settings
    runAsNonRoot: true              # Container must not run as root (UID 0)
    runAsUser: 1000               # Run as UID 1000
    runAsGroup: 1000              # Run as GID 1000
    fsGroup: 1000                 # Group ownership for volumes
  containers:
    - name: app
      image: aayushrai/online-boutique-frontend:v1.0.0
      securityContext:              # Container-level security settings
        allowPrivilegeEscalation: false   # Cannot gain more privileges
        readOnlyRootFilesystem: true       # Root filesystem is read-only
        capabilities:
          drop:
            - ALL                      # Drop all Linux capabilities
        seccompProfile:
          type: RuntimeDefault          # Use default seccomp profile
```

**Security fields explained:**

- `runAsNonRoot: true` — Prevents running as UID 0 (root). Container exits if image runs as root.
- `readOnlyRootFilesystem: true` — Container cannot write to `/`. Must use volume mounts for writable paths.
- `allowPrivilegeEscalation: false` — Prevents processes from gaining more privileges (e.g., via setuid).
- `capabilities.drop: [ALL]` — Removes all Linux capabilities (like `CAP_NET_ADMIN`, `CAP_SYS_ADMIN`).
- `seccompProfile: RuntimeDefault` — Applies default syscall filtering. Blocks dangerous system calls.

## Approach

1. Create a ServiceAccount for each microservice
2. Create minimal Roles (most services need no API access)
3. Create RoleBindings attaching Roles to ServiceAccounts
4. Update all Deployments to use `serviceAccountName`
5. Add Pod Security Context to all Deployments
6. Add Container Security Context to all containers
7. Verify pods still run correctly
8. Test that unauthorized access is blocked

## Tools Used

- kubectl — RBAC management
- `kubectl auth can-i` — permission testing

## Verify

```bash
# ServiceAccounts created
kubectl get sa -n online-boutique

# Roles created
kubectl get roles -n online-boutique

# RoleBindings created
kubectl get rolebindings -n online-boutique

# Test permissions
kubectl auth can-i get secrets --as=system:serviceaccount:online-boutique:frontend-sa -n online-boutique
# Expected: no

# Pods running with security context
kubectl get pod -n online-boutique -l app=frontend -o jsonpath='{.items[0].spec.securityContext.runAsNonRoot}'
# Expected: true
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `container has runAsNonRoot and image will run as root` | Image runs as root | Update Dockerfile to use `USER 1000` |
| `Read-only file system` | App tries to write to `/` | Mount an `emptyDir` volume for writable paths |
| `Forbidden: user cannot create resource` | Missing RBAC | Check Role has correct verbs and resources. Verify RoleBinding references correct SA |

## Interview Questions

**Q1: What is the difference between Role and ClusterRole?**

Role defines permissions within a single namespace. ClusterRole defines permissions across all namespaces (or cluster-scoped resources like nodes). Use Role for application-specific permissions. Use ClusterRole for operators, monitoring tools, or anything that needs cross-namespace access.

**Q2: Why set `automountServiceAccountToken: false`?**

By default, Kubernetes mounts a token into every pod that allows it to talk to the API server. Most application pods (like frontend, backend) never need this. An attacker who compromises the pod can use this token to access the cluster. Disabling it removes this attack vector.

**Q3: What is the principle of least privilege in Kubernetes?**

Give each pod the minimum permissions it needs to function. A frontend pod should not be able to read Secrets or delete Deployments. A database pod should not be able to create new pods. RBAC enforces this by creating specific Roles and binding them only to the ServiceAccounts that need them.