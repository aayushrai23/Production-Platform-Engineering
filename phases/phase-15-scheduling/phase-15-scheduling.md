# Phase 15 — Scheduling (Affinity, Taints, Tolerations)

**Block:** Production

## What

Control pod placement on nodes using node affinity, pod affinity/anti-affinity, taints, and tolerations to optimize performance, availability, and resource isolation.

## Why

Not all nodes are equal. Some have GPUs, more memory, or SSDs. You might want database pods on dedicated nodes, or ensure frontend pods spread across availability zones. Kubernetes scheduling defaults are naive — production requires explicit control.

## Prerequisites

- Phase 14 complete (NetworkPolicies working)
- Understanding of node labels, zones, and hardware differences

## Concept Overview

```
Scheduling Concepts:

Node Affinity:      Pod Anti-Affinity:        Taints & Tolerations:
┌─────────────┐    ┌─────────────┐          ┌───────────────────┐
│ Pod wants   │    │ Pod avoids  │          │ Node rejects      │
│ nodes with  │    │ nodes with  │          │ all pods          │
│ label "ssd" │    │ same app    │          │ except those      │
└─────────────┘    └─────────────┘          │ with "toleration" │
                                            └───────────────────┘

Examples:
- Database pods → nodes with label "disk=ssd"
- Frontend pods → spread across zones (anti-affinity)
- System pods → dedicated nodes (taints block others)
```

- **Node Affinity** — Pod prefers/requires nodes with specific labels.
- **Pod Anti-Affinity** — Pod avoids nodes that already have pods with specific labels (spreading).
- **Taints** — Nodes repel pods unless pods have matching tolerations.
- **Tolerations** — Pods declare they can tolerate specific taints.

## Basic Syntax / Commands

```bash
# Label a node
kubectl label nodes minikube disk=ssd

# View node labels
kubectl get nodes --show-labels

# View pod node assignment
kubectl get pods -o wide

# Taint a node
kubectl taint nodes minikube dedicated=frontend:NoSchedule

# Remove taint
kubectl taint nodes minikube dedicated=frontend:NoSchedule-
```

### node-affinity.yaml

```yaml
# node-affinity.yaml — Place pod on specific node type
apiVersion: apps/v1
kind: Deployment
metadata:
  name: redis
spec:
  replicas: 1
  selector:
    matchLabels:
      app: redis
  template:
    metadata:
      labels:
        app: redis
    spec:
      affinity:
        nodeAffinity:              # Schedule based on node labels
          requiredDuringSchedulingIgnoredDuringExecution:  # Hard requirement
            nodeSelectorTerms:
              - matchExpressions:
                  - key: disk       # Node label key
                    operator: In    # In, NotIn, Exists, DoesNotExist, Gt, Lt
                    values:
                      - ssd         # Node must have label disk=ssd
          preferredDuringSchedulingIgnoredDuringExecution:  # Soft preference
            - weight: 1
              preference:
                matchExpressions:
                  - key: zone
                    operator: In
                    values:
                      - us-east-1a
      containers:
        - name: redis
          image: redis:7-alpine
```

**Every field explained:**

- `nodeAffinity` — Pod scheduling preference/requirement based on node labels.
- `requiredDuringSchedulingIgnoredDuringExecution` — HARD requirement. Pod will NOT schedule if no matching node exists.
- `preferredDuringSchedulingIgnoredDuringExecution` — SOFT preference. Scheduler tries to match, but schedules elsewhere if no match.
- `nodeSelectorTerms` — Array of conditions. Pod must satisfy ALL terms in one element (OR across elements, AND within element).
- `matchExpressions` — List of label selectors. `operator: In` means label value must be in the list.
- `weight: 1` — For preferred rules, higher weight = stronger preference. Scheduler adds weights and picks highest.

### pod-anti-affinity.yaml

```yaml
# pod-anti-affinity.yaml — Spread pods across nodes
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
spec:
  replicas: 3
  selector:
    matchLabels:
      app: frontend
  template:
    metadata:
      labels:
        app: frontend
    spec:
      affinity:
        podAntiAffinity:           # Avoid pods with same labels
          requiredDuringSchedulingIgnoredDuringExecution:
            - labelSelector:         # Select pods to avoid
                matchExpressions:
                  - key: app
                    operator: In
                    values:
                      - frontend    # Avoid nodes with frontend pods
              topologyKey: kubernetes.io/hostname  # Spread across nodes
          # Alternative: spread across zones
          # topologyKey: topology.kubernetes.io/zone
      containers:
        - name: frontend
          image: aayushrai/online-boutique-frontend:v1.0.0
```

**Every field explained:**

- `podAntiAffinity` — Prevents pods from scheduling on nodes that already have matching pods.
- `labelSelector` — Selects which existing pods to consider. Here: pods with label `app: frontend`.
- `topologyKey` — Defines the "spread domain". `kubernetes.io/hostname` = one pod per node. `topology.kubernetes.io/zone` = one pod per availability zone.
- Use `podAffinity` (not anti) to co-locate pods (e.g., cache next to app server).

### taints-tolerations.yaml

```yaml
# taints-tolerations.yaml — Dedicated nodes for specific workloads
apiVersion: v1
kind: Node
metadata:
  name: minikube-m02              # A dedicated node (in real cluster)
spec:
  taints:                         # Taints are on the NODE
    - key: dedicated              # Taint key
      value: database             # Taint value
      effect: NoSchedule          # NoSchedule | PreferNoSchedule | NoExecute
---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: postgresql
spec:
  template:
    spec:
      tolerations:                # Tolerations are on the POD
        - key: dedicated          # Must match taint key
          operator: Equal         # Equal | Exists
          value: database         # Must match taint value
          effect: NoSchedule      # Must match taint effect
      containers:
        - name: postgresql
          image: postgres:15-alpine
```

**Every field explained:**

- `taints` (on Node) — Repel pods. Three effects:
  - `NoSchedule` — New pods cannot schedule here unless they tolerate.
  - `PreferNoSchedule` — Soft: scheduler tries to avoid, but can schedule if necessary.
  - `NoExecute` — Evicts existing pods that do not tolerate (used for node maintenance).
- `tolerations` (on Pod) — Declare the pod can tolerate specific taints. Must match key, value, and effect.
- `operator: Exists` — Tolerates any value for the key (useful for generic taints like `node.kubernetes.io/not-ready`).

## Approach

1. Label Minikube node with `disk=ssd` (simulation)
2. Add node affinity to Redis StatefulSet to prefer SSD nodes
3. Add pod anti-affinity to frontend Deployment to spread across nodes
4. Add taint to node for "database" workloads
5. Add toleration to PostgreSQL StatefulSet
6. Verify pods schedule correctly with `kubectl get pods -o wide`
7. Document scheduling decisions

## Tools Used

- kubectl — node and pod management
- `kubectl label` — node labeling
- `kubectl taint` — node tainting

## Verify

```bash
# Node labels
kubectl get nodes --show-labels
# Expected: disk=ssd label present

# Pods spread across nodes
kubectl get pods -l app=frontend -o wide
# Expected: Each pod on different node (if multi-node)

# Redis on SSD node
kubectl get pod -l app=redis -o wide
# Expected: NODE = minikube (the one with disk=ssd)

# PostgreSQL on dedicated node
kubectl get pod -l app=postgresql -o wide
# Expected: NODE = minikube-m02 (with taint)
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `Pending` pod | No node matches affinity/anti-affinity | Check node labels. Add labels or relax requirements |
| `Pending` pod | Taint without toleration | Add toleration to pod spec, or remove taint |
| Pods cluster on same node | Anti-affinity not configured | Add `podAntiAffinity` with `topologyKey: kubernetes.io/hostname` |

## Interview Questions

**Q1: What is the difference between node affinity and node selector?**

`nodeSelector` is the simplest form: pod MUST match node labels (hard requirement only). `nodeAffinity` is more powerful: supports hard requirements (`requiredDuringScheduling`) and soft preferences (`preferredDuringScheduling`), multiple label selectors, and operators like `In`, `NotIn`, `Exists`, `Gt`, `Lt`. Use `nodeSelector` for simple cases, `nodeAffinity` for complex scheduling logic.

**Q2: When would you use taints and tolerations instead of node affinity?**

Node affinity is "pod wants node". Taints are "node rejects pod". Use taints when you want to reserve nodes for specific workloads (e.g., "only database pods on these nodes") and prevent ALL other pods from scheduling there. Taints are more forceful — they protect nodes from accidental scheduling. Use both together: taint the node, then use affinity + toleration to place the right pods there.

**Q3: What is the difference between pod affinity and pod anti-affinity?**

Pod affinity co-locates pods ("put cache pod on same node as app pod"). Pod anti-affinity spreads pods ("do not put two frontend pods on the same node"). Use pod affinity for performance (reduce network latency between tightly coupled services). Use pod anti-affinity for availability (ensure replicas survive node failures). Both use `topologyKey` to define the spread domain (node, zone, region).