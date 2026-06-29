# Phase 13 — Resource Limits + HPA Autoscaling

**Block:** Production

## What

Set CPU and memory requests/limits for all containers, and configure the Horizontal Pod Autoscaler (HPA) to automatically scale pods based on CPU utilization.

## Why

Without resource limits, a single misbehaving pod can consume all node resources and crash the entire node. Without autoscaling, you either over-provision (waste money) or under-provision (downtime during traffic spikes).

## Prerequisites

- Phase 12 complete (security context applied)
- Minikube `metrics-server` addon enabled
- Understanding of CPU units (millicores) and memory units (Mi, Gi)

## Concept Overview

```
Resource Requests vs Limits:

┌─────────────────────────────────────────────────────────────┐
│                    Node Capacity: 4 CPU, 16GB RAM             │
│                                                              │
│   ┌──────────┐  ┌──────────┐  ┌──────────┐               │
│   │ Pod A    │  │ Pod B    │  │ Pod C    │               │
│   │ req: 1   │  │ req: 1   │  │ req: 1   │               │
│   │ lim: 2   │  │ lim: 2   │  │ lim: 2   │               │
│   └──────────┘  └──────────┘  └──────────┘               │
│                                                              │
│   Requests: 3 CPU used (scheduler reserved)                 │
│   Limits: 6 CPU possible (burstable, but throttled)         │
│   Available for new pods: 1 CPU (4 - 3)                     │
└─────────────────────────────────────────────────────────────┘
```

- **Requests** — What the scheduler uses to place pods. Sum of all requests on a node cannot exceed node capacity.
- **Limits** — What the container is allowed to use. Exceeding CPU limit = throttled. Exceeding memory limit = OOMKilled.

**HPA (Horizontal Pod Autoscaler):**

```
CPU Usage > 70% ──► HPA creates new pods ──► CPU Usage drops
CPU Usage < 30% ──► HPA deletes pods ──► Save resources
```

## Basic Syntax / Commands

```bash
# View node capacity
kubectl describe node

# View pod resource usage
kubectl top pod -n online-boutique

# Create HPA imperatively
kubectl autoscale deployment frontend --cpu-percent=70 --min=2 --max=10 -n online-boutique

# View HPA
kubectl get hpa -n online-boutique

# Describe HPA
kubectl describe hpa frontend-hpa -n online-boutique

# Delete HPA
kubectl delete hpa frontend-hpa -n online-boutique
```

### deployment-with-resources.yaml

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
spec:
  replicas: 2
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
          image: aayushrai/online-boutique-frontend:v1.0.0
          ports:
            - containerPort: 8080
          resources:
            requests:              # Guaranteed minimum resources
              cpu: 100m          # 100 millicores = 0.1 CPU core
              memory: 128Mi      # 128 Mebibytes
            limits:                # Maximum resources allowed
              cpu: 200m          # Can burst to 0.2 CPU, then throttled
              memory: 256Mi      # Hard limit. Exceed = OOMKill
```

**Every field explained:**

- `resources.requests.cpu: 100m` — Scheduler ensures the node has at least 0.1 CPU free before placing this pod. This is a "reservation" — other pods cannot use it.
- `resources.requests.memory: 128Mi` — Scheduler ensures 128MB RAM is available. If node has less, pod stays `Pending`.
- `resources.limits.cpu: 200m` — If container tries to use more than 0.2 CPU, it gets throttled (slowed down), not killed.
- `resources.limits.memory: 256Mi` — If container tries to allocate more than 256MB, the Linux OOM killer terminates the container. Kubernetes restarts it.

### hpa.yaml

```yaml
# hpa.yaml — Horizontal Pod Autoscaler
apiVersion: autoscaling/v2       # v2 supports multiple metrics
kind: HorizontalPodAutoscaler
metadata:
  name: frontend-hpa
  namespace: online-boutique
spec:
  scaleTargetRef:                # What to scale
    apiVersion: apps/v1
    kind: Deployment
    name: frontend
  minReplicas: 2                 # Never scale below this
  maxReplicas: 10                # Never scale above this
  metrics:                       # What to measure
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 70   # Scale up when CPU > 70% of request
  behavior:                        # Optional: customize scaling speed
    scaleDown:
      stabilizationWindowSeconds: 300  # Wait 5 min before scaling down
      policies:
        - type: Percent
          value: 10
          periodSeconds: 60
```

**Every field explained:**

- `scaleTargetRef` — Points to the Deployment (or StatefulSet) to scale.
- `minReplicas` — Safety floor. Prevents scaling to zero during low traffic.
- `maxReplicas` — Cost ceiling. Prevents runaway scaling during attacks or bugs.
- `metrics` — Array of metrics to monitor. Can be CPU, memory, or custom metrics (e.g., queue depth).
- `target.averageUtilization: 70` — Scale up when average CPU across all pods exceeds 70% of their `requests.cpu`.
- `behavior.scaleDown.stabilizationWindowSeconds` — Prevents flapping (scale down, then immediately scale up). Waits 5 minutes of sustained low usage before scaling down.

## Approach

1. Add resource requests/limits to all 11 Deployments
2. Use Google's original values as baseline, adjust based on testing
3. Enable `metrics-server` in Minikube
4. Create HPA for frontend (highest traffic)
5. Create HPA for currencyservice (highest QPS)
6. Generate load with loadgenerator
7. Watch HPA scale pods up
8. Stop load and watch HPA scale pods down
9. Document optimal resource values

## Tools Used

- kubectl — resource and HPA management
- metrics-server — provides CPU/memory metrics
- loadgenerator — generates traffic for HPA testing

## Verify

```bash
# Resources set on pods
kubectl get pod -n online-boutique -l app=frontend -o jsonpath='{.items[0].spec.containers[0].resources}'

# HPA created
kubectl get hpa -n online-boutique
# Expected: TARGETS = current%/70%, REPLICAS = 2

# Generate load
kubectl scale deployment loadgenerator -n online-boutique --replicas=1

# Watch scaling
kubectl get hpa frontend-hpa -n online-boutique -w
# Expected: REPLICAS increases from 2 to higher number

# Pod usage
kubectl top pod -n online-boutique
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `unable to get metrics` | metrics-server not running | `minikube addons enable metrics-server` |
| `Pending` after scaling | Insufficient node resources | Increase Minikube resources or reduce requests |
| `OOMKilled` | Memory limit too low | Increase `resources.limits.memory` |
| HPA not scaling | Target utilization not reached | Lower `averageUtilization` or generate more load |

## Interview Questions

**Q1: What is the difference between requests and limits?**

Requests are what the scheduler uses to place pods. The sum of requests on a node cannot exceed node capacity. Limits are what the container is actually allowed to use. CPU over limit = throttled (slowed). Memory over limit = OOMKilled (terminated). Requests <= Limits always.

**Q2: Why set both requests and limits instead of just limits?**

Requests guarantee the pod gets at least that much resource. Without requests, the scheduler might place too many pods on one node, causing resource contention. Limits prevent a single pod from consuming all resources. Together they ensure predictable performance and prevent noisy neighbors.

**Q3: What is the difference between HPA and VPA?**

HPA (Horizontal Pod Autoscaler) scales the NUMBER of pods — adds or removes replicas. VPA (Vertical Pod Autoscaler) scales the SIZE of pods — increases CPU/memory requests and limits. HPA is for stateless workloads (web servers). VPA is for stateful workloads (databases) or batch jobs. You generally do not use both on the same workload.