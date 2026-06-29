# Phase 16 — Prometheus + Grafana

**Block:** Observability

## What

Deploy Prometheus for metrics collection and Grafana for visualization. Configure ServiceMonitors to auto-discover application metrics, and create dashboards for key service health indicators.

## Why

You cannot operate what you cannot see. In production, you need to know: Is the app up? Is it slow? Is it erroring? Are resources sufficient? Prometheus collects time-series metrics. Grafana turns them into visual dashboards. Together they answer these questions.

## Prerequisites

- Phase 15 complete (scheduling configured)
- Understanding of HTTP endpoints, time-series data, and metrics formats
- Minikube with sufficient resources (Prometheus is memory-intensive)

## Concept Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Prometheus Architecture                  │
│                                                             │
│   ┌─────────────┐    ┌─────────────┐    ┌─────────────┐     │
│   │   Pod       │    │   Pod       │    │   Pod       │     │
│   │  (App)      │    │  (App)      │    │  (App)      │     │
│   │  /metrics   │    │  /metrics   │    │  /metrics   │     │
│   │  (HTTP)     │    │  (HTTP)     │    │  (HTTP)     │     │
│   └──────┬──────┘    └──────┬──────┘    └──────┬──────┘     │
│          │                  │                  │            │
│          └──────────────────┼──────────────────┘            │
│                             │                               │
│                    ┌─────────▼─────────┐                    │
│                    │  ServiceMonitor   │                    │
│                    │  (CRD)            │                    │
│                    │  Selects pods     │                    │
│                    │  with label       │                    │
│                    │  "metrics: enabled"│                   │
│                    └─────────┬─────────┘                    │
│                             │                               │
│                    ┌─────────▼───────────┐                  │
│                    │    Prometheus       │                  │
│                    │    (StatefulSet)    │                  │
│                    │    Scrapes /metrics │                  │
│                    │    every 15s        │                  │
│                    │    Stores in TSD    │                  │
│                    └─────────┬───────────┘                  │
│                             │                               │
│                    ┌─────────▼────────────┐                 │
│                    │      Grafana         │                 │
│                    │    (Deployment)      │                 │
│                    │    Queries PromQL    │                 │
│                    │    Renders dashboards│                 │
│                    └──────────────────────┘                 │
└─────────────────────────────────────────────────────────────┘
```

- **Prometheus** — Pull-based metrics collector. Scrapes HTTP `/metrics` endpoints.
- **ServiceMonitor** — Kubernetes CRD that tells Prometheus which pods to scrape.
- **Grafana** — Visualization tool. Queries Prometheus using PromQL.
- **TSDB** — Time-Series Database. Prometheus's built-in storage.

## Basic Syntax / Commands

```bash
# Add Prometheus Helm repo
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Prometheus + Grafana stack (kube-prometheus-stack)
helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace

# Port-forward Grafana
kubectl port-forward svc/prometheus-grafana 3000:80 -n monitoring

# Access Prometheus UI
kubectl port-forward svc/prometheus-kube-prometheus-prometheus 9090:9090 -n monitoring

# Check ServiceMonitors
kubectl get servicemonitors -n monitoring
```

### servicemonitor.yaml

```yaml
# servicemonitor.yaml — Tell Prometheus to scrape our app
apiVersion: monitoring.coreos.com/v1    # Custom Resource Definition (CRD)
kind: ServiceMonitor
metadata:
  name: online-boutique-metrics
  namespace: monitoring                   # Usually same as Prometheus
  labels:
    release: prometheus                  # Must match Prometheus label selector
spec:
  namespaceSelector:                      # Which namespaces to watch
    matchNames:
      - online-boutique
  selector:                               # Which services to scrape
    matchLabels:
      app: frontend                       # Scrape services with this label
  endpoints:                              # How to scrape
    - port: http                          # Service port name to scrape
      path: /metrics                      # Metrics endpoint path
      interval: 15s                       # Scrape every 15 seconds
      scrapeTimeout: 10s                  # Timeout for each scrape
```

**Every field explained:**

- `apiVersion: monitoring.coreos.com/v1` — ServiceMonitor is a CRD installed by the Prometheus Operator. Not a built-in Kubernetes resource.
- `metadata.labels.release: prometheus` — Prometheus Operator only discovers ServiceMonitors with matching labels. Must match the `serviceMonitorSelector` in your Prometheus CRD.
- `spec.namespaceSelector.matchNames` — List of namespaces to watch. Prometheus needs RBAC access to these namespaces.
- `spec.selector.matchLabels` — Selects Kubernetes Services (not pods directly). Prometheus discovers pods behind these services.
- `spec.endpoints` — Array of scrape configurations. Can have multiple ports per service.
- `port: http` — References the port name in the Service spec (not the number). Service must define `ports: - name: http`.
- `interval: 15s` — How often to scrape. Shorter = more data, more load. Production often uses 15-30s.

### prometheus-rules.yaml (Alerting Rules)

```yaml
# prometheus-rules.yaml — Define when to alert
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: online-boutique-alerts
  namespace: monitoring
  labels:
    release: prometheus
spec:
  groups:
    - name: frontend.rules
      rules:
        - alert: FrontendHighErrorRate
          expr: |                          # PromQL expression
            rate(http_requests_total{job="frontend",status=~"5.."}[5m]) > 0.1
            # Rate of 5xx errors over 5 minutes > 0.1 per second
          for: 2m                         # Must be true for 2 minutes before firing
          labels:
            severity: critical
          annotations:
            summary: "Frontend high error rate"
            description: "Frontend 5xx error rate is {{ $value }} errors/sec"
```

**Every field explained:**

- `expr` — PromQL query. Evaluated continuously. If result > 0 (or whatever threshold), alert fires.
- `for: 2m` — Alert only fires if condition is true for 2 minutes. Prevents flapping from transient spikes.
- `labels.severity` — Used by AlertManager to route alerts (e.g., critical → PagerDuty, warning → Slack).
- `annotations` — Human-readable information displayed in notifications.

## Approach

1. Install Prometheus Operator (`kube-prometheus-stack`) via Helm
2. Verify Prometheus and Grafana pods are running
3. Add `prometheus.io/scrape: "true"` labels to application Services
4. Create ServiceMonitors for each microservice
5. Verify targets are discovered in Prometheus UI
6. Create Grafana dashboards for:
   - Request rate, error rate, latency (RED metrics)
   - Pod resource usage (CPU, memory)
   - Node health
7. Create PrometheusRules for critical alerts
8. Test alerts by simulating failures

## Tools Used

- Helm — install Prometheus stack
- Prometheus — metrics collection and alerting
- Grafana — visualization and dashboards
- PromQL — query language for metrics

## Verify

```bash
# Prometheus pods running
kubectl get pods -n monitoring
# Expected: prometheus-server, prometheus-grafana, alertmanager = Running

# ServiceMonitors discovered
kubectl get servicemonitors -n monitoring
# Expected: online-boutique-metrics listed

# Targets in Prometheus UI
# Open http://localhost:9090/targets
# Expected: frontend, checkoutservice, etc. = UP

# Grafana dashboards
# Open http://localhost:3000 (admin/prom-operator)
# Expected: Dashboards showing request rates, error rates, latencies

# Metrics endpoint accessible
kubectl port-forward svc/frontend 8080:80 -n online-boutique &
curl http://localhost:8080/metrics
# Expected: Prometheus-format metrics (HELP, TYPE, values)
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| No targets found | ServiceMonitor label mismatch | Ensure `metadata.labels.release` matches Prometheus `serviceMonitorSelector` |
| Connection refused scraping | Wrong port name in ServiceMonitor | Use Service port name, not number. Check `kubectl get svc frontend -o yaml` |
| Grafana no data | Prometheus not scraping | Check Prometheus targets page. Verify pods expose `/metrics` |
| Prometheus OOMKilled | Too many metrics, too short interval | Increase memory limit. Increase scrape interval to 30s |

## Interview Questions

**Q1: What is the difference between logs and metrics?**

Metrics are numeric time-series data (CPU usage, request count, error rate). They are aggregated, cheap to store, and good for dashboards and alerts. Logs are textual records of events ("User 123 failed to checkout"). They are verbose, expensive to store, and good for debugging specific incidents. Use metrics for "what is happening?" and logs for "why did it happen?". Both are needed for full observability.

**Q2: What are the RED metrics?**

RED stands for Rate, Errors, Duration. Rate = requests per second. Errors = error rate (percentage of failed requests). Duration = request latency (p50, p95, p99). These three metrics cover the health of any request-serving service. For resources, use USE: Utilization, Saturation, Errors.

**Q3: Why does Prometheus use pull instead of push?**

Pull-based scraping means Prometheus controls when and what to scrape. Benefits: (1) Easier to detect if a target is down (no scrape = alert). (2) No need for complex push gateway infrastructure. (3) Single source of truth for configuration. (4) Can scrape multiple endpoints from one place. Push is used for short-lived jobs (batch jobs) that might finish before Prometheus scrapes them — these use the Pushgateway.