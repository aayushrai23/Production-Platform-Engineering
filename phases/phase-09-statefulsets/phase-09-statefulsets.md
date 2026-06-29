# Phase 9 — StatefulSets (PostgreSQL + Redis + RabbitMQ)

**Block:** Kubernetes

## What

Deploy stateful services using StatefulSets with persistent storage, stable network identity, and ordered deployment.

## Why

Databases and message queues need persistent storage that survives pod restarts. They need stable DNS names (`pod-0`, `pod-1`) for clustering. Deployments cannot provide these guarantees — StatefulSets can.

## Prerequisites

- Phase 8 complete (ConfigMaps and Secrets understood)
- Understanding of persistent storage concepts

## Concept Overview

```
Deployment vs StatefulSet:

Deployment:
  Pods: random names (nginx-7d8c9b4f5-x2k9m)
  Storage: shared (all pods use same PVC)
  Ordering: random startup/shutdown
  Use case: stateless apps (web servers, APIs)

StatefulSet:
  Pods: ordered names (redis-0, redis-1, redis-2)
  Storage: per-pod (each pod gets its own PVC)
  Ordering: sequential startup, reverse shutdown
  Use case: databases, message queues, anything needing identity
```

```
StatefulSet with PVC:
┌────────────────────────────────────────────────────────────┐
│                    StatefulSet: redis                      │
│                                                            │
│  ┌──────────┐      ┌──────────┐      ┌──────────┐          │
│  │  redis-0 │      │  redis-1 │      │  redis-2 │          │
│  │ 10.0.1.5 │      │ 10.0.1.6 │      │ 10.0.1.7 │          │
│  └────┬─────┘      └────┬─────┘      └────┬─────┘          │
│       │                 │                 │                │
│  ┌────▼─────┐      ┌────▼─────┐      ┌────▼─────┐          │
│  │  PVC-0   │      │  PVC-1   │      │  PVC-2   │          │
│  │ (1Gi)    │      │ (1Gi)    │      │ (1Gi)    │          │
│  └──────────┘      └──────────┘      └──────────┘          │
│                                                            │
│  DNS: redis-0.redis.default.svc.cluster.local              │
│       redis-1.redis.default.svc.cluster.local              │
│       redis-2.redis.default.svc.cluster.local              │
└────────────────────────────────────────────────────────────┘
```

## Basic Syntax / Commands

```bash
# Create a StatefulSet
kubectl apply -f statefulset.yaml

# List StatefulSets
kubectl get statefulsets

# List pods (note ordered naming)
kubectl get pods -l app=redis

# List PVCs (one per pod)
kubectl get pvc

# Scale a StatefulSet
kubectl scale statefulset redis --replicas=3

# Delete StatefulSet (pods deleted in reverse order)
kubectl delete statefulset redis
```

### statefulset.yaml

```yaml
# statefulset.yaml — Redis with persistent storage
apiVersion: apps/v1
kind: StatefulSet              # NOT Deployment — needs identity + storage
metadata:
  name: redis
  labels:
    app: redis
spec:
  serviceName: redis           # Headless service for stable DNS
  replicas: 1                  # Start with 1 (can scale later)
  selector:
    matchLabels:
      app: redis
  template:
    metadata:
      labels:
        app: redis
    spec:
      containers:
        - name: redis
          image: redis:7-alpine
          ports:
            - containerPort: 6379
              name: redis
          volumeMounts:
            - name: redis-data
              mountPath: /data     # Where Redis stores its data
          resources:
            requests:
              memory: 256Mi
              cpu: 100m
            limits:
              memory: 512Mi
              cpu: 200m
  volumeClaimTemplates:        # Creates one PVC per pod
    - metadata:
        name: redis-data
      spec:
        accessModes:
          - ReadWriteOnce      # Only one node can mount this volume
        resources:
          requests:
            storage: 1Gi        # Size of each PVC
```

**Every field explained:**

- `kind: StatefulSet` — Tells Kubernetes this needs ordered deployment and stable identity
- `spec.serviceName` — Must match a Headless Service (ClusterIP with `clusterIP: None`). Provides stable DNS: `redis-0.redis.default.svc.cluster.local`
- `spec.replicas` — Number of pods. StatefulSet creates them sequentially (0, then 1, then 2)
- `volumeClaimTemplates` — Template for PVCs. Creates `redis-data-redis-0`, `redis-data-redis-1`, etc.
- `accessModes: ReadWriteOnce` — Volume can be mounted by only one node at a time. Required for most block storage (AWS EBS, GCP PD)

### Headless Service

```yaml
# headless-service.yaml — Required for StatefulSet DNS
apiVersion: v1
kind: Service
metadata:
  name: redis                  # Must match StatefulSet.spec.serviceName
spec:
  clusterIP: None              # Headless — no load balancing, just DNS
  selector:
    app: redis
  ports:
    - port: 6379
      targetPort: 6379
```

**Headless Service explained:**

- `clusterIP: None` — No virtual IP assigned. DNS returns pod IPs directly
- DNS query for `redis-0.redis` returns `10.0.1.5` (pod-0's actual IP)
- Required for StatefulSets because each pod needs direct access to specific peers

## Approach

1. Create Headless Service for Redis
2. Create Redis StatefulSet with PVC
3. Verify pod is `Running` and PVC is `Bound`
4. Write data to Redis: `kubectl exec redis-0 -- redis-cli SET key value`
5. Delete the pod: `kubectl delete pod redis-0`
6. Verify StatefulSet recreates it
7. Read data back: `kubectl exec redis-0 -- redis-cli GET key`
8. Data should persist (PVC survived pod deletion)
9. Repeat for PostgreSQL and RabbitMQ

## Tools Used

- kubectl — StatefulSet management
- redis-cli — Redis testing
- psql — PostgreSQL testing
- rabbitmqctl — RabbitMQ testing

## Verify

```bash
# StatefulSet running
kubectl get statefulset redis
# Expected: READY = 1/1

# Pod has ordered name
kubectl get pods -l app=redis
# Expected: redis-0 (not random hash)

# PVC is bound
kubectl get pvc
# Expected: redis-data-redis-0 = Bound

# Data persists after pod deletion
kubectl exec redis-0 -- redis-cli SET testkey "hello"
kubectl delete pod redis-0
# Wait for recreation
kubectl exec redis-0 -- redis-cli GET testkey
# Expected: "hello"
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| Pending pod | PVC not bound | Check `kubectl get pvc`. If Pending, storage class may be missing. In Minikube: `minikube addons enable storage-provisioner` |
| Multi-Attach error | Trying to mount RWO volume on multiple nodes | Use `ReadWriteMany` for shared storage, or ensure pod stays on same node |
| CrashLoopBackOff | Redis config error | Check logs: `kubectl logs redis-0` |

## Interview Questions

**Q1: What is the difference between Deployment and StatefulSet?**

Deployments create pods with random names and shared storage. StatefulSets create pods with ordered names (`statefulset-0`, `statefulset-1`) and per-pod storage (each pod gets its own PVC). StatefulSets also deploy sequentially and delete in reverse order. Use Deployments for stateless apps, StatefulSets for databases and queues.

**Q2: Why does a StatefulSet need a Headless Service?**

A regular Service load-balances across all pods. A StatefulSet needs each pod to have a stable, predictable DNS name so peers can find each other (e.g., `redis-0.redis`, `redis-1.redis`). A Headless Service (`clusterIP: None`) returns the actual pod IPs instead of a virtual IP, enabling direct pod-to-pod communication.

**Q3: What happens if you delete a StatefulSet pod?**

The StatefulSet controller immediately creates a replacement pod with the SAME name and SAME PVC. The new pod mounts the existing PVC, so all data is preserved. This is self-healing for stateful workloads. In contrast, deleting a Deployment pod creates a new pod with a NEW name and NEW empty storage.