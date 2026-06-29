# Phase 17 — Loki + Promtail

**Block:** Observability

## What

Deploy Loki for log aggregation and Promtail for log shipping. Query logs using LogQL, correlate logs with metrics, and create Grafana dashboards for log-based alerts.

## Why

Metrics tell you WHAT is happening (error rate is high). Logs tell you WHY (the database connection timed out). Without centralized logging, debugging distributed systems across 11 microservices is impossible. You would need to `kubectl logs` on every pod individually.

## Prerequisites

- Phase 16 complete (Prometheus + Grafana running)
- Understanding of log formats, log levels, and log shipping

## Concept Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Logging Architecture                      │
│                                                              │
│   ┌─────────────┐    ┌─────────────┐    ┌─────────────┐ │
│   │   Pod       │    │   Pod       │    │   Pod       │ │
│   │  stdout     │    │  stdout     │    │  stdout     │ │
│   │  (logs)     │    │  (logs)     │    │  (logs)     │ │
│   └──────┬──────┘    └──────┬──────┘    └──────┬──────┘ │
│          │                  │                  │          │
│          └──────────────────┼──────────────────┘          │
│                             │                                │
│                    ┌─────────▼─────────┐                    │
│                    │     Promtail        │                    │
│                    │   (DaemonSet)       │                    │
│                    │   Runs on every node  │                    │
│                    │   Reads pod logs      │                    │
│                    │   Labels with K8s     │                    │
│                    │   metadata (pod, ns)  │                    │
│                    └─────────┬─────────┘                    │
│                             │                                │
│                    ┌─────────▼─────────┐                    │
│                    │       Loki          │                    │
│                    │    (StatefulSet)    │                    │
│                    │    Stores logs        │                    │
│                    │    Indexes by labels  │                    │
│                    │    (not full text)    │                    │
│                    └─────────┬─────────┘                    │
│                             │                                │
│                    ┌─────────▼─────────┐                    │
│                    │      Grafana        │                    │
│                    │   Queries LogQL     │                    │
│                    │   Shows log streams   │                    │
│                    └─────────────────────┘                    │
└─────────────────────────────────────────────────────────────┘
```

- **Promtail** — Log shipper. Runs as DaemonSet on every node. Reads container logs from `/var/log/pods`. Adds Kubernetes labels (pod name, namespace, container).
- **Loki** — Log storage. Stores logs with label-based indexing (not full-text). Much cheaper than Elasticsearch.
- **LogQL** — Query language. Like PromQL but for logs. `{app="frontend"} |= "error"`.

## Basic Syntax / Commands

```bash
# Add Grafana Helm repo (includes Loki stack)
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

# Install Loki + Promtail (loki-stack)
helm install loki grafana/loki-stack \
  --namespace monitoring \
  --set promtail.enabled=true

# Port-forward Loki
kubectl port-forward svc/loki 3100:3100 -n monitoring

# Query logs with LogQL (via Grafana or curl)
curl "http://localhost:3100/loki/api/v1/query_range?query=%7Bapp%3D%22frontend%22%7D"

# Check Promtail pods
kubectl get pods -n monitoring -l app=promtail
```

### promtail-config.yaml

```yaml
# promtail-config.yaml — Promtail scrape configuration
apiVersion: v1
kind: ConfigMap
metadata:
  name: promtail-config
  namespace: monitoring
data:
  promtail.yaml: |
    server:
      http_listen_port: 9080
      grpc_listen_port: 0
    positions:
      filename: /tmp/positions.yaml    # Tracks how much of each log file is read
    clients:
      - url: http://loki:3100/loki/api/v1/push  # Where to send logs
    scrape_configs:
      - job_name: kubernetes-pods      # Name of this scrape config
        kubernetes_sd_configs:         # Auto-discover pods via K8s API
          - role: pod                  # Discover all pods
            namespaces:                # Only these namespaces
              names:
                - online-boutique
        relabel_configs:               # Add/modify labels before sending
          - source_labels: [__meta_kubernetes_pod_name]
            target_label: pod          # Label: pod=<pod-name>
          - source_labels: [__meta_kubernetes_namespace]
            target_label: namespace    # Label: namespace=<namespace>
          - source_labels: [__meta_kubernetes_pod_container_name]
            target_label: container    # Label: container=<container-name>
          - source_labels: [__meta_kubernetes_pod_label_app]
            target_label: app          # Label: app=<app-label>
```

**Every field explained:**

- `positions.filename` — Promtail tracks how far it has read each log file. If Promtail restarts, it resumes from this position instead of re-reading everything.
- `clients` — Array of Loki endpoints to push logs to. Can have multiple for redundancy.
- `kubernetes_sd_configs` — Service discovery. Promtail queries the Kubernetes API to find pods. `role: pod` means discover all pods (not just services or nodes).
- `relabel_configs` — Transform labels. `source_labels` = existing labels from K8s metadata. `target_label` = new label name in Loki. This adds `pod`, `namespace`, `container`, and `app` labels to every log line.

### LogQL Query Examples

```logql
# All logs from frontend pods
{app="frontend"}

# Logs from frontend with "error" in the message
{app="frontend"} |= "error"

# Logs from checkoutservice with status code 500
{app="checkoutservice"} |= "status=500"

# Logs from all pods in online-boutique namespace
{namespace="online-boutique"}

# Rate of error logs per second
rate({app="frontend"} |= "error" [1m])

# Logs from a specific pod
{pod="frontend-7d8c9b4f5-x2k9m"}
```

**LogQL explained:**

- `{app="frontend"}` — Label selector. Like Prometheus label selectors. Filters which log streams to query.
- `|=` — Line filter. `|=` contains substring. `!=` does not contain. `|~` matches regex. `!~` does not match regex.
- `[1m]` — Time range for aggregation functions. `rate(...[1m])` = per-second rate over 1 minute.

## Approach

1. Install Loki + Promtail via Helm (`loki-stack`)
2. Verify Promtail DaemonSet runs on all nodes
3. Verify Loki StatefulSet is running
4. Configure Promtail to scrape `online-boutique` namespace
5. Add Loki as a data source in Grafana
6. Query logs in Grafana using LogQL
7. Create Grafana panels showing log volume and error rates
8. Correlate logs with metrics (e.g., high error rate → view logs for that time window)

## Tools Used

- Helm — install Loki stack
- Promtail — log shipping (DaemonSet)
- Loki — log storage and indexing
- LogQL — query language
- Grafana — log visualization

## Verify

```bash
# Promtail running on all nodes
kubectl get daemonset promtail -n monitoring
# Expected: DESIRED = CURRENT = READY (one per node)

# Loki running
kubectl get statefulset loki -n monitoring
# Expected: READY = 1/1

# Logs in Grafana
# Open Grafana → Explore → Select Loki data source
# Query: {app="frontend"}
# Expected: Log lines from frontend pods

# Logs queryable via API
curl -s "http://localhost:3100/loki/api/v1/query_range?query=%7Bapp%3D%22frontend%22%7D&limit=10" | jq '.data.result[].values'
# Expected: Array of [timestamp, log_line]
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| No logs in Grafana | Promtail not scraping | Check Promtail config `namespaceSelector`. Verify `kubernetes_sd_configs` |
| Failed to push logs | Loki not reachable | Check Loki service. Verify `clients.url` in Promtail config |
| Logs missing labels | Relabel config wrong | Check `relabel_configs` `source_labels` match K8s metadata fields |
| Loki OOMKilled | Too many logs, too many labels | Reduce label cardinality. Do not label with high-cardinality fields like `pod_ip` |

## Interview Questions

**Q1: What is the difference between Loki and Elasticsearch for log aggregation?**

Loki only indexes labels (metadata like pod name, namespace), not the full log content. This makes it much cheaper to operate (10x less storage, 10x less memory). Elasticsearch indexes everything, enabling full-text search but requiring massive resources. Loki is designed for cloud-native environments where you already have labels from Kubernetes. Use Elasticsearch if you need complex full-text search across unstructured logs. Use Loki for typical microservices logging where you filter by service and time range.

**Q2: Why is Promtail a DaemonSet and not a sidecar?**

A DaemonSet runs one Promtail pod per node, reading ALL container logs from `/var/log/pods`. This is efficient — one process per node instead of one per pod. A sidecar approach would add a log shipper container to every pod, increasing resource usage and complexity. Promtail uses Kubernetes API to discover pods and auto-attach labels, so it does not need to be in the pod's namespace.

**Q3: How do you correlate metrics and logs for debugging?**

In Grafana, you can link a metrics panel to a logs panel. For example: (1) Metrics show error rate spiked at 14:23. (2) Click the spike in Grafana. (3) Grafana opens the Explore view with LogQL query pre-filtered to the same time range and same service. (4) Logs show: `ERROR: database connection timeout to postgres:5432`. (5) Now you know the database was the root cause. This correlation between "what" (metrics) and "why" (logs) is the core of observability.