# Phase 4 — Minikube Setup + Cluster Architecture

**Block:** Kubernetes

## What

Install and configure Minikube locally, understand the Kubernetes cluster architecture (control plane, worker nodes, CNI, CSI), and verify the cluster is healthy.

## Why

Before deploying applications, you must understand what a Kubernetes cluster actually is — not just abstract concepts, but real processes running on your machine. This knowledge is essential for debugging node issues, network problems, and storage failures.

## Prerequisites

- Docker installed and running
- 8GB+ RAM available
- Phase 3 complete (images pushed to DockerHub)

## Concept Overview

```
┌─────────────────────────────────────────┐
│           YOUR MACHINE (Minikube)       │
│                                         │
│  ┌─────────────────────────────────┐    │
│  │     CONTROL PLANE (1 node)      │    │
│  │                                 │    │
│  │  ┌─────────┐  ┌──────────────┐  │    │
│  │  │ API     │  │ etcd         │  │    │
│  │  │ Server  │  │ (key-value   │  │    │
│  │  │         │  │  store)      │  │    │
│  │  └─────────┘  └──────────────┘  │    │
│  │  ┌─────────┐  ┌──────────────┐  │    │
│  │  │ Scheduler│  │ Controller  │  │    │
│  │  │         │  │ Manager      │  │    │
│  │  └─────────┘  └──────────────┘  │    │
│  └─────────────────────────────────┘    │
│                                         │
│  ┌─────────────────────────────────┐    │
│  │     WORKER NODE (same VM)       │    │
│  │                                 │    │
│  │  ┌─────────┐  ┌──────────────┐  │    │
│  │  │ kubelet │  │ Container    │  │    │
│  │  │         │  │ Runtime      │  │    │
│  │  └─────────┘  │ (Docker)     │  │    │
│  │  ┌─────────┐  └──────────────┘  │    │
│  │  │ kube-   │  ┌──────────────┐  │    │
│  │  │ proxy   │  │ CNI Plugin   │  │    │
│  │  │         │  │ (networking) │  │    │
│  │  └─────────┘  └──────────────┘  │    │
│  └─────────────────────────────────┘    │
└─────────────────────────────────────────┘
```

**Control Plane Components:**

- **API Server** — The front door. All `kubectl` commands go here.
- **etcd** — The database. Stores all cluster state.
- **Scheduler** — Decides which node runs which pod.
- **Controller Manager** — Watches and corrects drift (e.g., Deployment wants 3 replicas, controller ensures 3 exist).

**Worker Node Components:**

- **kubelet** — The node agent. Talks to API server, manages pods.
- **Container Runtime** — Actually runs containers (Docker, containerd).
- **kube-proxy** — Handles Service networking (iptables/IPVS rules).
- **CNI Plugin** — Pod-to-pod networking overlay.

## Basic Syntax / Commands

```bash
# Start Minikube with resources
minikube start --driver=docker --cpus=4 --memory=8192 --disk-size=20g

# Enable required addons
minikube addons enable ingress        # NGINX Ingress Controller
minikube addons enable metrics-server  # For HPA (CPU metrics)

# Verify cluster status
kubectl cluster-info
kubectl get nodes -o wide
kubectl get pods -n kube-system

# View Minikube dashboard
minikube dashboard

# SSH into Minikube node
minikube ssh

# Stop and delete
minikube stop
minikube delete
```

## Approach

1. Install Minikube (if not already installed)
2. Start with sufficient resources (4 CPU, 8GB RAM)
3. Enable ingress and metrics-server addons
4. Verify control plane pods are running
5. Understand CNI (Container Network Interface) — how pods talk to each other
6. Understand CSI (Container Storage Interface) — how pods get persistent storage
7. Document cluster architecture in `docs/cluster-architecture.md`

## Tools Used

- Minikube — local Kubernetes cluster
- kubectl — cluster CLI
- Docker — Minikube driver

## Verify

```bash
# Cluster is healthy
kubectl get nodes
# Expected: STATUS = Ready

# Control plane pods running
kubectl get pods -n kube-system
# Expected: etcd, kube-apiserver, kube-controller-manager, kube-scheduler = Running

# Addons enabled
minikube addons list | grep ingress
# Expected: ingress = enabled

# Can create a test pod
kubectl run test --image=nginx --restart=Never
kubectl get pod test
kubectl delete pod test
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `Unable to start VM: docker driver requires root` | Docker not running as current user | Add user to docker group: `sudo usermod -aG docker $USER` |
| `Exiting due to RSRC_INSUFFICIENT_CORES` | Machine has < 2 CPUs | Close other applications or use `--cpus=2` |
| `ImagePullBackOff` for test pod | Cannot reach DockerHub | Check internet connection, or use `--image-pull-policy=IfNotPresent` |

## Interview Questions

**Q1: What happens when you run `kubectl apply`?**

`kubectl` sends the YAML to the API Server. API Server validates it, stores it in etcd, and returns. The Controller Manager notices the new desired state and creates the resource. The Scheduler assigns it to a node. The kubelet on that node tells the container runtime to start the container.

**Q2: What is the difference between CNI and CSI?**

CNI (Container Network Interface) handles pod networking — assigning IPs, routing, network policies. CSI (Container Storage Interface) handles storage — attaching volumes, mounting them into pods, taking snapshots. They are separate plugins because networking and storage have different lifecycles and requirements.

**Q3: Why does Minikube run control plane and worker on the same node?**

Minikube is a single-node cluster for local development. In production, control plane nodes are separate from worker nodes for security and resilience. Minikube simplifies this so you can learn Kubernetes without managing multiple VMs.