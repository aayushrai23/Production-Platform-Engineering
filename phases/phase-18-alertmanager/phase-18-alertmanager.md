# Phase 18 — AlertManager

**Block:** Observability

## What

Configure AlertManager to route Prometheus alerts to appropriate channels (email, Slack, PagerDuty), group related alerts, suppress flapping, and define escalation policies.

## Why

Alerts without routing are noise. If every alert goes to everyone, people ignore them. AlertManager groups alerts by service, routes critical alerts to on-call engineers, and silences alerts during maintenance windows.

## Prerequisites

- Phase 17 complete (Loki + Promtail running)
- PrometheusRules defined in Phase 16
- Access to Slack workspace or email for testing

## Concept Overview

```
┌────────────────────────────────────────────────────────────────┐
│                    AlertManager Flow                           │
│                                                                │
│   Prometheus ──► AlertManager ──► Routing ──► Notification     │
│       │              │              │              │           │
│       │              │              ├──► critical ──► PagerDuty│
│       │              │              ├──► warning  ──► Slack    │    
│       │              │              └──► info      ──► Email   │
│       │              │                                         │ 
│       │              ├──► Grouping (by service, severity)      │
│       │              ├──► Inhibition (suppress related)        │
│       │              └──► Silencing (maintenance windows)      │
│       │                                                        │
│   Firing alerts ──► AlertManager evaluates routing tree        │
└────────────────────────────────────────────────────────────────┘
```

- **Routing** — Decides WHERE alerts go based on labels.
- **Grouping** — Batches related alerts into one notification ("5 pods down" instead of 5 separate messages).
- **Inhibition** — Suppresses less important alerts when a more severe one is firing (e.g., suppress "disk full" if "node down" is firing).
- **Silencing** — Temporarily mutes alerts during maintenance.

## Basic Syntax / Commands

```bash
# Check AlertManager status
kubectl get pods -n monitoring -l app.kubernetes.io/name=alertmanager

# Port-forward AlertManager UI
kubectl port-forward svc/prometheus-kube-prometheus-alertmanager 9093:9093 -n monitoring

# View alerts
# Open http://localhost:9093

# Create a silence
# Use AlertManager UI or API:
curl -X POST http://localhost:9093/api/v1/silences \
  -H "Content-Type: application/json" \
  -d '{"matchers":[{"name":"alertname","value":"FrontendHighErrorRate","isRegex":false}],"startsAt":"2024-01-01T00:00:00Z","endsAt":"2024-01-01T01:00:00Z","createdBy":"admin","comment":"Maintenance window"}'
```

### alertmanager-config.yaml

```yaml
# alertmanager-config.yaml — Routing and notification config
apiVersion: v1
kind: Secret
metadata:
  name: alertmanager-config
  namespace: monitoring
type: Opaque
stringData:
  alertmanager.yml: |
    global:
      smtp_smarthost: 'smtp.gmail.com:587'    # SMTP server for email
      smtp_from: 'alerts@example.com'         # From address
      smtp_auth_username: 'alerts@example.com'
      smtp_auth_password: 'your-app-password' # Use Secret in production
      slack_api_url: 'https://hooks.slack.com/services/YOUR/WEBHOOK/URL'

    route:                                      # Root routing rule
      receiver: 'default'                       # Default receiver
      group_by: ['alertname', 'service']        # Group alerts by these labels
      group_wait: 30s                           # Wait 30s before sending first notification
      group_interval: 5m                        # Wait 5m between notifications for same group
      repeat_interval: 4h                       # Re-send every 4h if still firing
      routes:                                   # Sub-routes
        - match:                                # Route critical alerts
            severity: critical
          receiver: 'pagerduty-critical'
          continue: true                        # Also send to other matching routes
        - match:
            severity: warning
          receiver: 'slack-warnings'

    receivers:                                  # Notification endpoints
      - name: 'default'
        email_configs:
          - to: 'oncall@example.com'

      - name: 'pagerduty-critical'
        pagerduty_configs:
          - service_key: '<pagerduty-integration-key>'
            description: '{{ .GroupLabels.alertname }}'

      - name: 'slack-warnings'
        slack_configs:
          - channel: '#alerts'
            title: 'Kubernetes Alert'
            text: '{{ range .Alerts }}{{ .Annotations.summary }}
{{ end }}'

    inhibit_rules:                              # Suppress less severe alerts
      - source_match:
          severity: 'critical'
        target_match:
          severity: 'warning'
        equal: ['alertname', 'service']           # Must match these labels
```

**Every field explained:**

- `global` — Default settings for all notification channels.
- `route` — Root routing tree. Alerts start here and traverse down matching routes.
- `group_by` — Alerts with same values for these labels are grouped into one notification. Prevents spam.
- `group_wait` — Wait time before sending first notification. Allows multiple related alerts to arrive and be grouped.
- `group_interval` — Minimum time between notifications for the same group.
- `repeat_interval` — How often to re-send if alert is still firing. Prevents alert fatigue.
- `routes` — Sub-routes evaluated in order. `match` = label selector. `continue: true` = alert can match multiple routes.
- `receivers` — Actual notification endpoints. One receiver can have multiple configs (email + Slack).
- `inhibit_rules` — When a critical alert fires, suppress warning alerts with same `alertname` and `service`.

## Approach

1. Configure AlertManager with routing rules
2. Set up Slack webhook for warning alerts
3. Set up email for informational alerts
4. (Optional) Set up PagerDuty for critical alerts
5. Create test PrometheusRule that always fires
6. Verify alert appears in AlertManager UI
7. Verify notification received in Slack/email
8. Test silencing during "maintenance window"
9. Test inhibition (critical suppresses warning)
10. Document escalation runbook

## Tools Used

- AlertManager — alert routing and notification
- PrometheusRules — alert definitions
- Slack — team notifications
- Email — formal alerts
- PagerDuty — on-call paging (optional)

## Verify

```bash
# AlertManager running
kubectl get pods -n monitoring -l app.kubernetes.io/name=alertmanager
# Expected: Running

# AlertManager UI accessible
kubectl port-forward svc/prometheus-kube-prometheus-alertmanager 9093:9093 -n monitoring
# Open http://localhost:9093
# Expected: Status page shows config, Silences page empty

# Test alert fires
# Create a PrometheusRule that always triggers
# Wait 2 minutes
# Expected: Alert appears in AlertManager UI

# Notification received
# Check Slack #alerts channel
# Expected: Message with alert summary
```

## Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| Alerts not routing | Label mismatch | Check `match` labels in route vs alert labels in PrometheusRule |
| Slack webhook fails | Wrong URL or channel | Test webhook with `curl`. Verify channel exists and bot has access |
| Duplicate notifications | Missing `group_by` | Add `group_by` to route. Ensure related alerts share labels |
| Alerts not inhibiting | `equal` labels mismatch | Verify source and target alerts have same values for `equal` labels |

## Interview Questions

**Q1: What is the difference between Prometheus alerting and AlertManager?**

Prometheus evaluates rules and decides WHEN to alert ("error rate > 10% for 5 minutes"). AlertManager decides WHERE to send alerts (Slack, PagerDuty, email), HOW to group them ("5 pods down" instead of 5 messages), and WHEN to suppress them (maintenance windows, inhibition). Prometheus fires alerts. AlertManager manages the notification lifecycle.

**Q2: Why use `group_by` in AlertManager?**

Without grouping, 100 pods failing generates 100 separate notifications. With `group_by: ['service']`, you get ONE notification: "100 pods in service frontend are down." This prevents alert fatigue and makes on-call engineers more effective. Grouping is essential in microservices environments where one root cause (database down) affects many pods.

**Q3: What is alert inhibition and when do you use it?**

Inhibition suppresses less important alerts when a more severe related alert is firing. Example: If "node-down" is critical, suppress "disk-full" warnings for that node — the disk alert is irrelevant because the node is already down. This reduces noise during major incidents when many secondary alerts would otherwise fire.