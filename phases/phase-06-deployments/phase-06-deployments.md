# Phase 6 — Deployments + ReplicaSets

**Block:** Kubernetes

## What

Replace manual pods with Deployments that manage ReplicaSets, enabling self-healing, rolling updates, and declarative scaling.

## Why

A standalone pod dies forever if the node fails. A Deployment ensures the desired number of replicas always run, handles rolling updates without downtime, and allows easy rollback if an update breaks something.

## Prerequisites

- Phase 5 complete (understand pods)
- Minikube running

## Concept Overview

```
┌─────────────────────────────────────────────┐
│              Deployment                     │
│  ┌─────────────────────────────────────┐    │
│  │           ReplicaSet                │    │
│  │  ┌─────────┐ ┌─────────┐ ┌─────────┐│    │
│  │  │  Pod 1  │ │  Pod 2  │ │  Pod 3  ││    │
│  │  │ (nginx) │ │ (nginx) │ │ (nginx) ││    │
│  │  └─────────┘ └─────────┘ └─────────┘│    │
│  └─────────────────────────────────────┘    │
└─────────────────────────────────────────────┘
```

- **Deployment** — Declares desired state ("I want 3 nginx pods")
- **ReplicaSet** — Ensures the desired number of pods exist (creates/deletes pods)
- **Pod** — The actual running container

You interact with the Deployment. Kubernetes handles the ReplicaSet and Pods.

## Basic Syntax / Commands

```bash
# Create a deployment imperatively
kubectl create deployment nginx --image=nginx:1.25 --replicas=3

# Scale a deployment
kubectl scale deployment nginx --replicas=5

# Update image (rolling update)
kubectl set image deployment/nginx nginx=nginx:1.26

# Check rollout status
kubectl rollout status deployment/nginx

# View rollout history
kubectl rollout history deployment/nginx

# Rollback to previous version
kubectl rollout undo deployment/nginx

# Rollback to specific revision
kubectl rollout undo deployment/nginx --to-revision=2

# Delete deployment
kubectl delete deployment nginx
```

### deployment.yaml (Declarative)

```yaml
# deployment.yaml — Production-grade deployment
apiVersion: apps/v1           # apps API group for Deployments
kind: Deployment             # Resource type
metadata:
  name: nginx-deployment     # Deployment name
  labels:                    # Labels for the Deployment itself
    app: nginx
spec:
  replicas: 3                # Desired number of pod replicas
  selector:                  # How Deployment finds pods it manages
    matchLabels:               # Must match pod template labels
      app: nginx
  strategy:                  # How to update pods
    type: RollingUpdate        # Gradually replace old pods with new ones
    rollingUpdate:
      maxSurge: 1            # Max pods above desired during update
      maxUnavailable: 0      # Min pods available during update
  template:                  # Pod template — defines what each pod looks like
    metadata:
      labels:                # Labels applied to every pod created
        app: nginx
    spec:
      containers:
        - name: nginx
          image: nginx:1.25  # Container image
          ports:
            - containerPort: 80
          resources:         # CPU/memory limits
            requests:        # Guaranteed minimum resources
              cpu: 100m      # 100 millicores = 0.1 CPU
              memory: 128Mi
            limits:          # Maximum resources allowed
              cpu: 200m
              memory: 256Mi
```

**Every field explained:**

- `apiVersion: apps/v1` — Deployments are in the `apps` API group (not core `v1` like Pods)
- `kind: Deployment` — Resource type. Creates a ReplicaSet automatically
- `spec.replicas: 3` — If pods die, ReplicaSet creates new ones until 3 exist
- `spec.selector.matchLabels` — Deployment finds its pods by these labels. Must match `template.metadata.labels`
- `spec.strategy.type: RollingUpdate` — Default. Replaces pods one by one. Alternative: `Recreate` (kills all, then creates all — downtime)
- `spec.strategy.rollingUpdate.maxSurge: 1` — During update, can have up to 4 pods (3 desired + 1 surge)
- `spec.strategy.rollingUpdate.maxUnavailable: 0` — During update, all 3 pods must stay available (no downtime)
- `spec.template` — Identical to a Pod spec. Every pod created by this Deployment uses this template
- `spec.template.spec.containers[0].resources.requests` — Scheduler uses this to find a node with enough capacity
- `spec.template.spec.containers[0].resources.limits` — If container exceeds this, it gets throttled (CPU) or killed (memory)

## Approach

1. Write `deployment.yaml` for nginx (learning example)
2. Apply it: `kubectl apply -f manifests/deployment.yaml`
3. Verify 3 replicas running
4. Scale to 5: edit `replicas` in YAML, re-apply
5. Update image to 1.26: edit `image` in YAML, re-apply
6. Watch rolling update: `kubectl get pods -w`
7. Rollback: `kubectl rollout undo`
8. Clean up

## Tools Used

- kubectl — deployment management
- Minikube — local cluster

## Verify

```bash
# Deployment created
kubectl get deployment nginx-deployment
# Expected: READY = 3/3

# ReplicaSet exists
kubectl get rs
# Expected: 1 ReplicaSet with 3 desired, 3 current

# Pods running
kubectl get pods -l app=nginx
# Expected: 3 pods, all Running

# Rolling update works
kubectl set image deployment/nginx-deployment nginx=nginx:1.26
kubectl rollout status deployment/nginx-deployment
# Expected: deployment successfully rolled out

# Rollback works
kubectl rollout undo deployment/nginx-deployment
kubectl get pods -l app=nginx -o jsonpath='{.items[0].spec.containers[0].image}'
# Expected: nginx:1.25
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `0/3 pods ready` | Resource requests too high for node | Reduce `resources.requests` or add node resources |
| `ImagePullBackOff` after update | New image tag does not exist | Verify image name. Check `kubectl describe pod` |
| Rollout stuck | New pods crash (bad image) | `kubectl rollout undo`. Check logs of new pods |

## Interview Questions

**Q1: What is the relationship between Deployment, ReplicaSet, and Pod?**

Deployment manages ReplicaSet. ReplicaSet manages Pods. You interact with Deployment. When you update a Deployment, it creates a new ReplicaSet with the new pod template and gradually scales it up while scaling the old ReplicaSet down. Old ReplicaSets are kept for rollback.

**Q2: What is the difference between RollingUpdate and Recreate strategies?**

RollingUpdate replaces pods gradually (old pods stay running until new pods are ready). Zero downtime but requires extra resources during update. Recreate kills all old pods first, then creates new ones. Has downtime but uses fewer resources. Use RollingUpdate for web services, Recreate for databases during major migrations.

**Q3: What happens if you set `resources.limits.memory` too low?**

The container gets OOMKilled (Out Of Memory Killed) by the Linux kernel. Kubernetes restarts the container. If it keeps happening, you get CrashLoopBackOff. The fix is to increase the memory limit or optimize the application.