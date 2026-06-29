# Phase 11 — Full App Running on Minikube

**Block:** Kubernetes

## What

Deploy the complete Online Boutique application on Minikube: all 11 microservices, Redis, ConfigMaps, Secrets, Services, and Ingress working together end-to-end.

## Why

This is the integration milestone. All previous phases were building blocks. Now we verify they work together. If something breaks, we debug it. This is the closest to a real production deployment before we add security, monitoring, and CI/CD.

## Prerequisites

- Phases 4-10 complete
- All images pushed to DockerHub
- Minikube running with ingress addon

## Concept Overview

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         ONLINE BOUTIQUE ON MINIKUBE                         │
│                                                                             │
│   ┌─────────────┐                                                           │
│   │   Ingress   │  online-boutique.local → frontend:80                      │
│   └──────┬──────┘                                                           │
│          │                                                                  │
│   ┌──────▼──────┐    ┌─────────────┐    ┌─────────────┐                     │
│   │  frontend   │───►│  checkoutservice───►  paymentservice                 │
│   │   (HTTP)    │    │  (gRPC)           │  (gRPC)                          │
│   └──────┬──────┘    └──────┬──────┘    └─────────────┘                     │
│          │                  │                                               │
│   ┌──────┼──────┐    ┌──────▼──────┐    ┌─────────────┐                     │
│   │      │      │    │  cartservice │───►│  redis-cart  │                   │
│   │      │      │    │  (gRPC)      │    │  (StatefulSet)│                  │
│   ▼      ▼      ▼    └─────────────┘    └─────────────┘                     │
│ product currency recommend                                                  │
│ catalog  service ations                                                     │
│ service  (gRPC)  service                                                    │
│ (gRPC)           (gRPC)                                                     │
│                                                                             │
│   ┌─────────────┐    ┌─────────────┐                                        │
│   │ shipping    │    │   email     │                                        │
│   │ service     │    │   service   │                                        │
│   │ (gRPC)      │    │   (gRPC)    │                                        │
│   └─────────────┘    └─────────────┘                                        │
│                                                                             │
│   ┌─────────────┐                                                           │
│   │ loadgenerator│  → frontend:80 (simulates traffic)                       │
│   │ (Locust)     │                                                          │
│   └─────────────┘                                                           │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Basic Syntax / Commands

```bash
# Apply all manifests in order
kubectl apply -f manifests/00-namespaces/
kubectl apply -f manifests/01-configmaps/
kubectl apply -f manifests/02-secrets/
kubectl apply -f manifests/03-storage/
kubectl apply -f manifests/04-deployments/
kubectl apply -f manifests/05-services/
kubectl apply -f manifests/06-ingress/

# Or use the Makefile
make deploy

# Check everything is running
kubectl get pods -n online-boutique

# Check services
kubectl get svc -n online-boutique

# Access the app
minikube service frontend -n online-boutique --url
# Or with Ingress:
echo "$(minikube ip) online-boutique.local" | sudo tee -a /etc/hosts
open http://online-boutique.local

# View logs
kubectl logs -n online-boutique -l app=frontend --tail=100

# Scale a service
kubectl scale deployment frontend -n online-boutique --replicas=3
```

## Approach

1. Create `online-boutique` namespace
2. Create ConfigMap with all service addresses
3. Create Secret with Redis password
4. Create Redis StatefulSet + Headless Service + PVC
5. Create Deployments for all 11 services
6. Create ClusterIP Services for all internal services
7. Create NodePort or Ingress for frontend
8. Create loadgenerator Deployment
9. Verify all pods are Running
10. Access the website in browser
11. Verify checkout flow works end-to-end
12. Run loadgenerator and verify traffic

## Tools Used

- kubectl — apply and verify
- Minikube — local cluster and access
- Browser — end-to-end testing
- Locust — load testing (via loadgenerator)

## Verify

```bash
# All pods running
kubectl get pods -n online-boutique
# Expected: 11 app pods + 1 redis pod + 1 loadgenerator pod = all Running

# Services exist
kubectl get svc -n online-boutique
# Expected: frontend, checkoutservice, cartservice, etc.

# Website loads
curl -s http://online-boutique.local | head -20
# Expected: HTML with product listings

# Can add to cart and checkout
# (Manual browser test: browse products, add to cart, checkout)

# Loadgenerator running
kubectl logs -n online-boutique -l app=loadgenerator --tail=20
# Expected: Locust traffic logs
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `ImagePullBackOff` | Image not found on DockerHub | Verify image name and tag. Check `kubectl describe pod` |
| `CrashLoopBackOff` | App cannot connect to dependency | Check env vars (ConfigMap). Verify Service names match |
| `Pending` | Insufficient resources | Check `kubectl describe node`. Reduce resource requests or increase Minikube resources |
| Frontend shows no products | `productcatalogservice` not reachable | Check `kubectl get svc productcatalogservice`. Verify port matches |
| Cart not persisting | Redis not reachable or not StatefulSet | Verify Redis StatefulSet is Running. Check `REDIS_ADDR` env var |

## Interview Questions

**Q1: How do you debug a microservice that is not starting in Kubernetes?**

Follow this order: (1) `kubectl get pods` — check status. (2) `kubectl describe pod <name>` — check events (ImagePullBackOff, FailedScheduling). (3) `kubectl logs <pod>` — check application errors. (4) `kubectl get events --sort-by=.lastTimestamp` — cluster-wide events. (5) If still stuck, `kubectl exec -it <pod> -- /bin/sh` and debug from inside.

**Q2: What order do you apply Kubernetes manifests?**

Namespaces first (other resources need a namespace). Then ConfigMaps and Secrets (pods need them at startup). Then Storage (PVCs). Then Deployments/StatefulSets (they create pods). Then Services (they need pods as endpoints). Then Ingress (needs Services). This order prevents race conditions where pods fail because their dependencies do not exist yet.

**Q3: How do you know if your microservices are actually talking to each other correctly?**

(1) Check endpoints: `kubectl get endpoints <service>` — should show pod IPs. (2) Check logs: each service logs its gRPC calls. (3) Trace a request: frontend logs → checkoutservice logs → paymentservice logs. (4) Use distributed tracing (OpenTelemetry) to follow requests across services. (5) Health checks: ensure readiness probes pass before traffic is sent.