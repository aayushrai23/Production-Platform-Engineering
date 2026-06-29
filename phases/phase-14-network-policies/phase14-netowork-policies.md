# Phase 14 — Network Policies

**Block:** Production

## What

Implement Kubernetes Network Policies to enforce zero-trust networking — only allow necessary communication between services and block everything else.

## Why

By default, all pods in a Kubernetes cluster can talk to all other pods. This is a security risk. If an attacker compromises one pod (e.g., loadgenerator), they can reach every other pod including databases. Network Policies restrict traffic to only what is required.

## Prerequisites

- Phase 13 complete (HPA working)
- Understanding of TCP/IP, ports, and CIDR notation
- CNI plugin that supports Network Policies (Calico, Cilium, Weave)

## Concept Overview

```
Default (No NetworkPolicy):                    With NetworkPolicy:
┌─────────────────────┐                        ┌─────────────────────┐
│   Pod A ──► Pod B   │                        │   Pod A ──► Pod B   │
│   Pod A ──► Pod C   │                        │   Pod A ──X Pod C   │
│   Pod D ──► Pod B   │                        │   Pod D ──X Pod B   │
│   ANY ───► ANY      │                        │   Only allowed      │
└─────────────────────┘                        │   traffic flows     │ 
                                               └─────────────────────┘
```

**Default behavior:** Deny all ingress and egress. You must explicitly allow traffic.

**Key concepts:**

- `podSelector` — Selects which pods the policy applies to
- `namespaceSelector` — Selects pods from specific namespaces
- `ingress` — Incoming traffic rules
- `egress` — Outgoing traffic rules

## Basic Syntax / Commands

```bash
# List NetworkPolicies
kubectl get networkpolicies -n online-boutique

# Describe a NetworkPolicy
kubectl describe networkpolicy allow-frontend -n online-boutique

# Test connectivity between pods
kubectl exec -n online-boutique pod/frontend-xxx -- wget -qO- http://checkoutservice:5050

# Test blocked connectivity (should hang or fail)
kubectl exec -n online-boutique pod/loadgenerator-xxx -- wget -qO- http://redis-cart:6379
```

### default-deny.yaml

```yaml
# default-deny.yaml — Block ALL traffic by default
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-all
  namespace: online-boutique
spec:
  podSelector: {}      # {} = applies to ALL pods in this namespace
  policyTypes:         # What to control
    - Ingress
    - Egress
  # No ingress/egress rules = deny everything
```

**Every field explained:**

- `podSelector: {}` — Empty selector matches ALL pods in the namespace. This is the "default deny" pattern.
- `policyTypes` — List of policy directions. `Ingress` = incoming traffic. `Egress` = outgoing traffic.
- No `ingress` or `egress` rules means: deny all incoming and all outgoing traffic.

### allow-frontend.yaml

```yaml
# allow-frontend.yaml — Allow specific traffic to frontend
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend-ingress
  namespace: online-boutique
spec:
  podSelector:              # Which pods does this policy apply to?
    matchLabels:
      app: frontend         # Only applies to pods with label app=frontend
  policyTypes:
    - Ingress
  ingress:                  # Rules for incoming traffic
    - from:                 # Who can send traffic TO frontend?
        - namespaceSelector: {}   # Any namespace (for Ingress Controller)
        - podSelector:            # OR from these specific pods
            matchLabels:
              app: loadgenerator
      ports:                # Which ports are allowed?
        - protocol: TCP
          port: 8080        # Only port 8080
```

**Every field explained:**

- `spec.podSelector.matchLabels` — This policy only affects pods labeled `app: frontend`.
- `ingress[0].from` — Array of sources allowed to send traffic. Can be `podSelector`, `namespaceSelector`, or `ipBlock` (CIDR ranges).
- `ingress[0].from[0].namespaceSelector: {}` — Allows traffic from any namespace. Used for Ingress Controllers which often run in the `ingress-nginx` namespace.
- `ingress[0].ports` — Only these ports are open. Traffic to other ports is dropped.

### allow-checkoutservice.yaml

```yaml
# allow-checkoutservice.yaml — Allow checkoutservice to call dependencies
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-checkoutservice-egress
  namespace: online-boutique
spec:
  podSelector:
    matchLabels:
      app: checkoutservice
  policyTypes:
    - Egress
  egress:
    - to:                   # Where can checkoutservice send traffic?
        - podSelector:
            matchLabels:
              app: cartservice
        - podSelector:
            matchLabels:
              app: productcatalogservice
        - podSelector:
            matchLabels:
              app: currencyservice
        - podSelector:
            matchLabels:
              app: shippingservice
        - podSelector:
            matchLabels:
              app: paymentservice
        - podSelector:
            matchLabels:
              app: emailservice
      ports:
        - protocol: TCP
          port: 53            # DNS resolution
        - protocol: UDP
          port: 53
```

## Approach

1. Apply default-deny NetworkPolicy (all traffic blocked)
2. Verify app breaks (expected — nothing can talk)
3. Create allow-ingress policy for frontend (from Ingress Controller + loadgenerator)
4. Create allow-egress policies for each service based on dependency graph from Phase 1
5. Create allow-dns policy (all pods need DNS to resolve service names)
6. Test end-to-end: website loads, checkout works
7. Verify unauthorized access is blocked (e.g., loadgenerator cannot reach Redis)
8. Document the network topology

## Tools Used

- kubectl — NetworkPolicy management
- busybox/curl — connectivity testing
- `kubectl exec` — run commands inside pods

## Verify

```bash
# NetworkPolicies applied
kubectl get networkpolicies -n online-boutique

# App still works
curl http://online-boutique.local
# Expected: Website loads

# Unauthorized access blocked
kubectl exec -n online-boutique deployment/loadgenerator -- wget --timeout=2 -qO- http://redis-cart:6379
# Expected: Timeout or connection refused

# DNS still works
kubectl exec -n online-boutique deployment/frontend -- nslookup checkoutservice
# Expected: Resolves to ClusterIP
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| App completely broken after default-deny | Forgot to allow DNS | Add egress rule for UDP/TCP port 53 |
| Ingress cannot reach frontend | Forgot to allow from ingress namespace | Add `namespaceSelector` for `ingress-nginx` namespace |
| Service-to-service calls fail | Missing egress rule | Check dependency graph from Phase 1, add all required egress rules |

## Interview Questions

**Q1: What is the default network behavior in Kubernetes without NetworkPolicies?**

All pods can communicate with all other pods across all namespaces. There is no network segmentation by default. This is convenient for development but dangerous in production. NetworkPolicies add a zero-trust layer where only explicitly allowed traffic flows.

**Q2: What happens if you apply a default-deny policy but forget to allow DNS?**

All pods lose the ability to resolve service names. Since Kubernetes Services are discovered via DNS (`checkoutservice.default.svc.cluster.local`), the app breaks completely. You must explicitly allow egress to the cluster DNS service (CoreDNS) on UDP/TCP port 53.

**Q3: Can NetworkPolicies block traffic from outside the cluster?**

No. NetworkPolicies only control pod-to-pod traffic within the cluster. For external traffic, use Ingress rules, cloud security groups, or a Web Application Firewall (WAF). Some CNI plugins (Cilium) extend NetworkPolicies to support Layer 7 (HTTP) filtering and external IP blocking.