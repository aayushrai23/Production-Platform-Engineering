# Phase 10 — Ingress + Ingress Controller

**Block:** Kubernetes

## What

Expose the frontend service to the outside world using an Ingress resource and the NGINX Ingress Controller, with path-based routing and TLS termination.

## Why

NodePort exposes services on high ports (30000-32767) and does not support path-based routing or TLS. LoadBalancer provisions expensive cloud resources. Ingress is the production standard: HTTP routing, TLS, path rules, all on standard ports 80/443.

## Prerequisites

- Phase 9 complete (StatefulSets running)
- Minikube with ingress addon enabled
- Understanding of HTTP, DNS, and TLS basics

## Concept Overview

```
┌─────────────────────────────────────────────────────────────┐
│                        USER REQUEST                         │
│                           │                                 │
│                    ┌──────▼──────┐                          │
│                    │   Ingress   │                          │
│                    │  Controller │  (NGINX, Traefik, etc.)  │
│                    │   (Pod)       │                        │
│                    └──────┬──────┘                          │
│                           │                                 │
│              ┌────────────┼────────────┐                    │
│              │            │            │                    │
│         ┌───▼───┐   ┌───▼───┐   ┌───▼───┐                   │
│         │Service│   │Service│   │Service│                   │
│         │frontend│   │api    │   │admin  │                  │
│         └───┬───┘   └───┬───┘   └───┬───┘                   │
│         ┌───▼───┐   ┌───▼───┐   ┌───▼───┐                   │
│         │ Pod   │   │ Pod   │   │ Pod   │                   │
│         └───────┘   └───────┘   └───────┘                   │
│                                                             │
│   Ingress rules:                                            │
│   /        → frontend:80                                    │
│   /api     → api:8080                                       │
│   /admin   → admin:8080                                     │
└─────────────────────────────────────────────────────────────┘
```

- **Ingress** — Kubernetes resource that defines routing rules
- **Ingress Controller** — The actual proxy (NGINX, Traefik, HAProxy) that implements those rules

## Basic Syntax / Commands

```bash
# Verify ingress controller is running
kubectl get pods -n ingress-nginx

# Create an Ingress
kubectl apply -f ingress.yaml

# List Ingresses
kubectl get ingress

# Get Ingress details
kubectl describe ingress online-boutique

# In Minikube, get the access URL
minikube service ingress-nginx-controller -n ingress-nginx --url

# Or add host entry and test
echo "$(minikube ip) online-boutique.local" | sudo tee -a /etc/hosts
curl http://online-boutique.local
```

### ingress.yaml

```yaml
# ingress.yaml — HTTP routing rules
apiVersion: networking.k8s.io/v1    # Ingress API version
kind: Ingress
metadata:
  name: online-boutique               # Ingress name
  annotations:                        # Controller-specific config
    nginx.ingress.kubernetes.io/rewrite-target: /
    # Rewrites /api/v1/users to /v1/users before sending to backend
spec:
  ingressClassName: nginx             # Which controller to use
  rules:                              # Routing rules
    - host: online-boutique.local     # Domain name (optional, can use IP)
      http:
        paths:
          - path: /                   # URL path
            pathType: Prefix          # Match: / and everything under it
            backend:                  # Where to send traffic
              service:
                name: frontend        # Target Service name
                port:
                  number: 80          # Target Service port
```

**Every field explained:**

- `apiVersion: networking.k8s.io/v1` — Ingress moved to networking API in K8s 1.19+
- `metadata.annotations` — Controller-specific settings. `rewrite-target` tells NGINX to strip the matched path
- `spec.ingressClassName` — Selects which Ingress Controller handles this Ingress. `nginx` is the NGINX controller
- `spec.rules` — Array of host-based rules. Can have multiple hosts (e.g., `api.example.com`, `www.example.com`)
- `spec.rules[0].host` — Domain name. If omitted, matches all hosts (useful for IP-based access)
- `spec.rules[0].http.paths` — Array of path rules, evaluated in order
- `path: /` — Matches all paths (since every URL starts with `/`)
- `pathType: Prefix` — Matches if URL starts with this path. Other options: `Exact` (exact match), `ImplementationSpecific` (controller-defined)
- `backend.service.name` — Name of the Kubernetes Service to route to
- `backend.service.port.number` — Port on the Service (not the pod's `targetPort`)

### TLS Ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: online-boutique-tls
spec:
  ingressClassName: nginx
  tls:                                # TLS configuration
    - hosts:
        - online-boutique.local
      secretName: boutique-tls-secret  # Secret containing cert + key
  rules:
    - host: online-boutique.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: frontend
                port:
                  number: 80
```

**TLS explained:**

- `tls` — Array of TLS configurations. Each has `hosts` (domains) and `secretName`
- `secretName` — References a Kubernetes Secret of type `kubernetes.io/tls`
- The Secret must contain `tls.crt` (certificate) and `tls.key` (private key)
- Ingress Controller terminates TLS and forwards plain HTTP to the backend service

## Approach

1. Verify NGINX Ingress Controller is installed in Minikube
2. Create a basic Ingress routing `/` to frontend Service
3. Add `/etc/hosts` entry for `online-boutique.local`
4. Test: `curl http://online-boutique.local`
5. Create a TLS Secret (self-signed for local dev)
6. Update Ingress to use TLS
7. Test HTTPS: `curl -k https://online-boutique.local`
8. Document the Ingress rules

## Tools Used

- kubectl — Ingress management
- NGINX Ingress Controller — HTTP proxy
- openssl — TLS certificate generation
- Minikube — local access

## Verify

```bash
# Ingress controller running
kubectl get pods -n ingress-nginx
# Expected: ingress-nginx-controller = Running

# Ingress created
kubectl get ingress online-boutique
# Expected: CLASS = nginx, HOSTS = online-boutique.local

# Can access via Ingress
minikube service ingress-nginx-controller -n ingress-nginx --url
# Or with hosts file:
curl http://online-boutique.local
# Expected: HTML response from frontend

# TLS works
curl -k -I https://online-boutique.local
# Expected: HTTP/2 200
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `404 Not Found` from Ingress | Backend Service does not exist or has wrong selector | Verify `kubectl get svc frontend` and `kubectl get endpoints frontend` |
| `502 Bad Gateway` | Pod not running or wrong port | Check pod status and container port. Ensure Service `targetPort` matches container |
| Ingress not created | Wrong API version | Use `apiVersion: networking.k8s.io/v1` (not `extensions/v1beta1`) |

## Interview Questions

**Q1: What is the difference between Ingress and Ingress Controller?**

Ingress is a Kubernetes resource — a YAML file that declares routing rules ("send /api to api-service"). Ingress Controller is the actual software (NGINX, Traefik) that reads Ingress resources and configures itself to implement those rules. You can have multiple Ingress Controllers in a cluster, each handling different Ingresses via `ingressClassName`.

**Q2: Why use Ingress instead of LoadBalancer Service?**

LoadBalancer provisions one cloud load balancer per Service. At $15-20/month each, this gets expensive with many services. Ingress uses ONE load balancer (or NodePort in bare metal) and routes based on host/path. It also provides TLS termination, rate limiting, and path rewriting — features LoadBalancer Services do not have.

**Q3: Where does TLS termination happen in an Ingress setup?**

TLS terminates at the Ingress Controller. The client sends HTTPS to the Ingress Controller, which decrypts the traffic and forwards plain HTTP to the backend Service. This is standard because: (1) managing certs in one place is easier, (2) backend services do not need to handle TLS complexity, (3) the internal network is trusted. For end-to-end encryption, use service mesh (mTLS).