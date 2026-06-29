Phase 23 — Blue-Green + Canary Deployments
Block
CI/CD
What
Implement zero-downtime deployment strategies: Blue-Green (instant switch) and Canary (gradual traffic shift). Use Kubernetes native tools and service mesh concepts.
Why
Rolling updates (default) are good but have limitations: old and new versions run simultaneously, rollback is slow, and you cannot test production traffic on the new version before switching. Blue-Green and Canary solve these problems.
Prerequisites
Phase 22 complete (deployment pipeline working)
Understanding of traffic routing and load balancing
Optional: Istio or Linkerd for advanced canary (we will use native K8s)
Concept Overview
plain
Blue-Green Deployment:

┌─────────────────┐         ┌─────────────────┐
│   Blue (v1)     │         │   Green (v2)    │
│   100% traffic  │◄────────│   0% traffic    │
│   Live          │  Switch │   Idle/Test     │
└─────────────────┘         └─────────────────┘
        │                           │
        │   After testing green     │
        │   Switch Service selector   │
        ▼                           ▼
┌─────────────────┐         ┌─────────────────┐
│   Blue (v1)     │         │   Green (v2)    │
│   0% traffic    │         │   100% traffic  │
│   Standby       │         │   Live          │
└─────────────────┘         └─────────────────┘

Instant rollback: Switch selector back to Blue
plain
Canary Deployment:

Time ──────────────────────────────────────────────►

T0:  v1 = 100%    v2 = 0%     (deploy v2, no traffic)
T1:  v1 = 90%     v2 = 10%    (shift 10% traffic)
T2:  v1 = 50%     v2 = 50%    (shift more traffic)
T3:  v1 = 0%      v2 = 100%   (full rollout)

Monitor error rate, latency at each step.
If errors spike, rollback to v1 immediately.
Basic Syntax / Commands
bash
# Blue-Green: Create green deployment
kubectl apply -f blue-green/green-deployment.yaml

# Test green (no production traffic)
kubectl port-forward deployment/frontend-green 8081:8080

# Switch traffic: update Service selector to green
kubectl patch svc frontend -p '{"spec":{"selector":{"version":"green"}}}'

# Rollback: switch back to blue
kubectl patch svc frontend -p '{"spec":{"selector":{"version":"blue"}}}'

# Canary: Create canary deployment with fewer replicas
kubectl apply -f canary/canary-deployment.yaml

# Shift traffic using Service weights (requires Ingress or mesh)
# Native K8s: use separate Service + Ingress weight
blue-green-deployment.yaml
yaml
# blue-green/green-deployment.yaml — New version (green)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend-green           # Separate deployment for green
  labels:
    app: frontend
    version: green               # Label for Service selector switching
spec:
  replicas: 3
  selector:
    matchLabels:
      app: frontend
      version: green
  template:
    metadata:
      labels:
        app: frontend
        version: green
    spec:
      containers:
        - name: frontend
          image: aayushrai/online-boutique-frontend:v1.1.0  # NEW version
          ports:
            - containerPort: 8080
blue-green-service.yaml
yaml
# blue-green/service.yaml — Service switches between blue and green
apiVersion: v1
kind: Service
metadata:
  name: frontend
spec:
  type: ClusterIP
  selector:
    app: frontend
    version: blue    # Change to "green" to switch traffic
  ports:
    - port: 80
      targetPort: 8080
Blue-Green explained:
Two identical deployments: frontend-blue (v1) and frontend-green (v2).
Service selector points to version: blue initially.
Deploy green, test it (port-forward, smoke tests).
Switch Service selector to version: green — instant traffic switch.
If problems, switch back to blue — instant rollback.
Trade-off: doubles resource usage (both deployments run).
canary-deployment.yaml
yaml
# canary/canary-deployment.yaml — Small percentage of new version
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend-canary
  labels:
    app: frontend
    track: canary
spec:
  replicas: 1              # 1 canary pod vs 9 stable pods = 10% traffic
  selector:
    matchLabels:
      app: frontend
      track: canary
  template:
    metadata:
      labels:
        app: frontend
        track: canary
    spec:
      containers:
        - name: frontend
          image: aayushrai/online-boutique-frontend:v1.1.0
          ports:
            - containerPort: 8080
canary-ingress.yaml (NGINX Ingress)
yaml
# canary/ingress-canary.yaml — Weight-based routing
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: frontend-canary
  annotations:
    nginx.ingress.kubernetes.io/canary: "true"
    nginx.ingress.kubernetes.io/canary-weight: "10"   # 10% to canary
    nginx.ingress.kubernetes.io/canary-by-header: "X-Canary"
    nginx.ingress.kubernetes.io/canary-by-header-value: "always"
spec:
  ingressClassName: nginx
  rules:
    - host: online-boutique.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: frontend-canary
                port:
                  number: 80
Canary explained:
Stable deployment runs 9 replicas (90% traffic).
Canary deployment runs 1 replica (10% traffic).
Ingress annotation canary-weight: "10" routes 10% of traffic to canary.
Monitor error rate and latency for canary pods.
If healthy, increase weight to 50%, then 100%.
If unhealthy, set weight to 0% — instant rollback.
Header-based canary: X-Canary: always forces canary for testing.
Approach
Implement Blue-Green for frontend
Deploy green, test with port-forward
Switch Service selector, verify traffic flows to green
Rollback by switching selector back to blue
Implement Canary for frontend
Deploy canary with 10% weight
Monitor metrics (error rate, latency)
Gradually increase weight: 10% → 50% → 100%
Document rollback procedure
Tools Used
kubectl — deployment and service management
NGINX Ingress — canary weight routing
Prometheus/Grafana — monitoring canary health
curl — traffic testing
Verify
bash
# Blue-Green: Green deployment running
kubectl get pods -l app=frontend
# Expected: frontend-blue-* and frontend-green-* pods

# Traffic on green
kubectl patch svc frontend -p '{"spec":{"selector":{"version":"green"}}}'
curl http://online-boutique.local
# Expected: v1.1.0 response (check version header or response)

# Rollback to blue
kubectl patch svc frontend -p '{"spec":{"selector":{"version":"blue"}}}'
curl http://online-boutique.local
# Expected: v1.0.0 response

# Canary: 10% traffic
kubectl get ingress frontend-canary -o yaml | grep canary-weight
# Expected: "10"

# Monitor canary metrics
# Grafana: filter by pod=frontend-canary-*
# Expected: Similar error rate and latency as stable
Common Errors & Fixes
Table
Error	Cause	Fix
Traffic not splitting	Ingress annotation typo	Verify nginx.ingress.kubernetes.io/canary: "true"
Canary gets 0 traffic	Weight set to 0	Increase canary-weight annotation
Session stickiness breaks canary	Cookie-based routing	Use header-based canary for testing: X-Canary: always
Rollback slow	DNS caching	Reduce TTL. Use kubectl rollout undo for Deployment rollback
Interview Questions
Q1: When would you use Blue-Green vs Canary vs Rolling Update?
Rolling Update (default): Good for most deployments. Gradual, resource-efficient. Rollback is slow (re-deploy old version). Blue-Green: Good when you need instant rollback and can afford double resources. Used for critical deployments where downtime is unacceptable. Canary: Good when you want to test new version with real production traffic before full rollout. Used for risky changes where you want to validate with a small user subset. Many teams use all three: Canary for feature releases, Blue-Green for major migrations, Rolling for routine patches.
Q2: How do you monitor a canary deployment?
Monitor four golden signals for canary pods vs stable pods: (1) Latency — p95/p99 should not increase. (2) Errors — error rate should match or be lower than stable. (3) Traffic — verify correct percentage is routing to canary. (4) Saturation — CPU/memory should not spike. Use Prometheus to compare rate(http_requests_total{track="canary"}) vs rate(http_requests_total{track="stable"}). If canary metrics degrade, immediately set canary weight to 0%.
Q3: What is the main risk of Blue-Green deployment?
Resource cost — you run two full sets of pods simultaneously. In a large cluster, this doubles resource usage. Also, database schema changes are tricky: green might need a new schema while blue uses the old one. For schema changes, use expand-contract pattern (add new columns first, deploy green, remove old columns later). Never do breaking schema changes with Blue-Green without careful planning.
