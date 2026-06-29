# Phase 5 — First Pod (Imperative)

**Block:** Kubernetes

## What

Create a pod manually using imperative `kubectl` commands, inspect its lifecycle, and understand the difference between imperative and declarative approaches.

## Why

Before writing YAML, you should understand what a pod actually is — the smallest deployable unit in Kubernetes. Imperative commands are fast for debugging and learning, but declarative YAML is required for production.

## Prerequisites

- Phase 4 complete (Minikube running)
- `kubectl` configured to talk to Minikube

## Concept Overview

A Pod is a group of one or more containers that share:

- **Network namespace** — same IP address, same localhost
- **Storage volumes** — can mount shared disks
- **Lifecycle** — created and destroyed together

```
┌────────────────────────────────────┐
│              Pod                   │
│  ┌─────────┐    ┌─────────┐        │
│  │Container│    │Container│        │
│  │   A     │    │   B     │        │
│  │ (app)   │    │ (sidecar)│       │
│  └─────────┘    └─────────┘        │
│  Shared IP: 10.244.0.5             │
│  Shared Volumes: /data             │
└────────────────────────────────────┘
```

**Pod lifecycle states:**

- **Pending** — Pod created, waiting for scheduling or image pull
- **Running** — At least one container is running
- **Succeeded** — All containers exited with code 0 (job completed)
- **Failed** — All containers exited with non-zero code
- **Unknown** — Node cannot be reached

## Basic Syntax / Commands

```bash
# Create a pod imperatively
kubectl run nginx --image=nginx --restart=Never

# Create a pod with specific port
kubectl run nginx --image=nginx --restart=Never --port=80

# List pods
kubectl get pods

# Get detailed pod info
kubectl describe pod nginx

# View pod logs
kubectl logs nginx

# Execute command inside pod
kubectl exec nginx -- ls /usr/share/nginx/html

# Get shell inside pod
kubectl exec -it nginx -- /bin/sh

# Port-forward to access pod locally
kubectl port-forward nginx 8080:80

# Delete pod
kubectl delete pod nginx
```

### Basic pod.yaml (Declarative)

```yaml
# pod.yaml — The simplest Kubernetes resource
apiVersion: v1           # Kubernetes API version for Pod
kind: Pod                # Resource type
metadata:
  name: nginx-pod        # Unique name in this namespace
  labels:                # Key-value pairs for selection
    app: nginx
spec:                    # Desired state of the pod
  containers:            # List of containers in this pod
    - name: nginx        # Container name (unique within pod)
      image: nginx:1.25  # Container image to pull
      ports:
        - containerPort: 80   # Port the container listens on
```

**Every field explained:**

- `apiVersion: v1` — Pods are in the core API group, version v1
- `kind: Pod` — Resource type. Other kinds: Deployment, Service, ConfigMap
- `metadata.name` — Unique identifier. Used in `kubectl get pod <name>`
- `metadata.labels` — Used by Services and Deployments to select this pod
- `spec.containers` — Array because a pod can have multiple containers
- `spec.containers[0].name` — Logical name for the container
- `spec.containers[0].image` — Docker image. Format: `registry/image:tag`
- `spec.containers[0].ports` — Documents which ports are used. Does NOT expose them (that's the Service's job)

## Approach

1. Create a pod imperatively: `kubectl run nginx --image=nginx`
2. Inspect it: `kubectl get pod nginx -o yaml`
3. Save the YAML output to `manifests/pod.yaml`
4. Delete the imperative pod
5. Recreate it declaratively: `kubectl apply -f manifests/pod.yaml`
6. Verify it's the same
7. Experiment: add env vars, resource limits, volume mounts
8. Delete and clean up

## Tools Used

- kubectl — Kubernetes CLI
- Minikube — local cluster

## Verify

```bash
# Pod is running
kubectl get pod nginx-pod
# Expected: STATUS = Running, READY = 1/1

# Can access nginx via port-forward
kubectl port-forward nginx-pod 8080:80 &
curl http://localhost:8080
# Expected: Welcome to nginx!

# Logs are accessible
kubectl logs nginx-pod
# Expected: nginx startup logs

# Can execute commands
kubectl exec nginx-pod -- nginx -v
# Expected: nginx version
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `ImagePullBackOff` | Image not found or no internet | Check image name. For local images: `minikube image load <image>` |
| `CrashLoopBackOff` | Container exits immediately | Check logs: `kubectl logs <pod>`. Fix application error |
| `Pending` | No node has resources | Check node capacity: `kubectl describe node`. Reduce resource requests |

## Interview Questions

**Q1: What is the difference between a pod and a container?**

A container is a single process with its own filesystem and network. A pod is a wrapper around one or more containers that share network and storage. Pods are the smallest deployable unit in Kubernetes. You never deploy a bare container — you always deploy a pod.

**Q2: Why would a pod have multiple containers?**

Sidecar pattern: a main application container plus helper containers. Examples: log shipper (Fluent Bit), proxy (Envoy), config reloader. They share the same network namespace so localhost communication works, and they share volumes for file exchange.

**Q3: What is the difference between imperative and declarative kubectl?**

Imperative: `kubectl run`, `kubectl create` — you tell Kubernetes WHAT to do. Fast for debugging, not reproducible. Declarative: `kubectl apply -f file.yaml` — you tell Kubernetes WHAT you WANT. Stored in git, reproducible, version-controlled. Production always uses declarative.