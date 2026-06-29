# Phase 25 — Mock Interview + Troubleshooting Scenarios

**Block:** Capstone

---

## What

Practice real-world troubleshooting scenarios: CrashLoopBackOff, ImagePullBackOff, OOMKilled, Pending Pods, PVC issues, DNS failures, Ingress failures, NetworkPolicy blocking, and RBAC denials.

## Why

Knowing Kubernetes theory is not enough. In production, you debug under pressure with users complaining and managers asking for ETAs. These scenarios simulate that pressure and build muscle memory for common issues.

## Prerequisites

- Phases 0–24 complete
- All tools installed and working
- Comfortable with `kubectl`, `logs`, `describe`, `exec`

---

## Troubleshooting Methodology

```
1. OBSERVE     → kubectl get pods, kubectl get events
2. IDENTIFY    → What is the symptom? CrashLoopBackOff? Pending?
3. DIAGNOSE    → kubectl describe, kubectl logs, kubectl exec
4. HYPOTHESIZE → What could cause this? Resource? Config? Network?
5. TEST        → Make a change, verify fix
6. DOCUMENT    → Add to runbook so next person knows
```

---

## General Commands

```bash
kubectl get pods -A -o wide                    # All pods, all namespaces
kubectl get events --sort-by=.lastTimestamp    # Recent events
kubectl describe pod <pod-name>                # Detailed pod info
kubectl logs <pod-name> --previous             # Logs from crashed container
kubectl exec -it <pod-name> -- /bin/sh         # Shell into pod
kubectl get pod <pod-name> -o yaml             # Full pod spec
kubectl top pod                                # Resource usage
```

---

## Scenario 1 — CrashLoopBackOff

**Symptom:** Pod status is `CrashLoopBackOff`. Container starts, crashes, restarts, repeats.

```bash
# Check logs
kubectl logs <pod-name>
# Look for: panic, stack trace, connection refused, missing env var

# Check previous container logs (if current crashed immediately)
kubectl logs <pod-name> --previous

# Check events
kubectl describe pod <pod-name> | grep -A 10 Events
# Look for: Back-off restarting failed container
```

**Common Causes:**
- Application error (panic, unhandled exception)
- Missing environment variable or ConfigMap
- Cannot connect to dependency (database, cache)
- Liveness probe too aggressive (kills healthy container)

**Fix:** Fix application code, add missing env vars, fix dependency connectivity, or adjust probes.

---

## Scenario 2 — ImagePullBackOff

**Symptom:** Pod status is `ImagePullBackOff`. Kubernetes cannot pull the container image.

```bash
# Check events
kubectl describe pod <pod-name> | grep -A 5 Events
# Look for: Failed to pull image, manifest unknown, unauthorized
```

**Common Causes:**
- Wrong image name or tag
- Image does not exist in registry
- Registry authentication failed
- Network issue (cannot reach registry)

**Fix:** Verify image name/tag. Check `docker pull` locally. Ensure image exists in registry. Check `imagePullSecrets` for private registries.

---

## Scenario 3 — OOMKilled

**Symptom:** Pod status is `OOMKilled`. Container exceeded memory limit.

```bash
# Check pod description
kubectl describe pod <pod-name> | grep -A 5 "Last State"
# Expected: Reason: OOMKilled

# Check memory usage
kubectl top pod <pod-name>
# Compare usage to limits
```

**Common Causes:**
- Memory leak in application
- Memory limit set too low
- Sudden traffic spike

**Fix:** Increase `resources.limits.memory`, optimize application memory usage, or add HPA to handle load.

---

## Scenario 4 — Pending Pods

**Symptom:** Pod status is `Pending`. Never transitions to `Running`.

```bash
# Check events
kubectl describe pod <pod-name> | grep -A 10 Events
# Look for: Insufficient cpu, Insufficient memory, FailedScheduling

# Check node resources
kubectl describe node
# Look for: Allocatable vs Requested resources
```

**Common Causes:**
- Node has insufficient CPU/memory
- No node matches node affinity/selector
- Taint on node, no toleration on pod
- PVC not bound (waiting for storage)

**Fix:** Reduce resource requests, add nodes, fix affinity/taints, or check PVC status.

---

## Scenario 5 — PVC Pending

**Symptom:** PVC status is `Pending`. Never binds to a PV.

```bash
# Check PVC
kubectl get pvc
# Expected: STATUS = Pending

# Check events
kubectl describe pvc <pvc-name>
# Look for: no persistent volumes available, storage class not found
```
Phase 25 — Mock Interview + Troubleshooting Scenarios
Block
Capstone
What
Practice real-world troubleshooting scenarios: CrashLoopBackOff, ImagePullBackOff, OOMKilled, Pending Pods, PVC issues, DNS failures, Ingress failures, NetworkPolicy blocking, and RBAC denials.
Why
Knowing Kubernetes theory is not enough. In production, you debug under pressure with users complaining and managers asking for ETAs. These scenarios simulate that pressure and build muscle memory for common issues.
Prerequisites
Phases 0-24 complete
All tools installed and working
Comfortable with kubectl, logs, describe, exec
Concept Overview
plain
Troubleshooting Methodology:

1. OBSERVE     → kubectl get pods, kubectl get events
2. IDENTIFY    → What is the symptom? CrashLoopBackOff? Pending?
3. DIAGNOSE    → kubectl describe, kubectl logs, kubectl exec
4. HYPOTHESIZE → What could cause this? Resource? Config? Network?
5. TEST        → Make a change, verify fix
6. DOCUMENT    → Add to runbook so next person knows
Basic Syntax / Commands
bash
# General troubleshooting commands
kubectl get pods -A -o wide                    # All pods, all namespaces
kubectl get events --sort-by=.lastTimestamp    # Recent events
kubectl describe pod <pod-name>                # Detailed pod info
kubectl logs <pod-name> --previous             # Logs from crashed container
kubectl exec -it <pod-name> -- /bin/sh        # Shell into pod
kubectl get pod <pod-name> -o yaml            # Full pod spec
kubectl top pod                                # Resource usage
Scenario 1: CrashLoopBackOff
Symptom: Pod status is CrashLoopBackOff. Container starts, crashes, restarts, repeats.
Diagnosis:
bash
# Check logs
kubectl logs <pod-name>
# Look for: panic, stack trace, connection refused, missing env var

# Check previous container logs (if current crashed immediately)
kubectl logs <pod-name> --previous

# Check events
kubectl describe pod <pod-name> | grep -A 10 Events
# Look for: Back-off restarting failed container

# Common causes:
# - Application error (panic, unhandled exception)
# - Missing environment variable or ConfigMap
# - Cannot connect to dependency (database, cache)
# - Liveness probe too aggressive (kills healthy container)
Fix: Fix application code, add missing env vars, fix dependency connectivity, or adjust probes.
Scenario 2: ImagePullBackOff
Symptom: Pod status is ImagePullBackOff. Kubernetes cannot pull the container image.
Diagnosis:
bash
# Check events
kubectl describe pod <pod-name> | grep -A 5 Events
# Look for: Failed to pull image, manifest unknown, unauthorized

# Common causes:
# - Wrong image name or tag
# - Image does not exist in registry
# - Registry authentication failed
# - Network issue (cannot reach registry)
Fix: Verify image name/tag. Check docker pull locally. Ensure image exists in registry. Check imagePullSecrets for private registries.
Scenario 3: OOMKilled
Symptom: Pod status is OOMKilled. Container exceeded memory limit.
Diagnosis:
bash
# Check pod description
kubectl describe pod <pod-name> | grep -A 5 "Last State"
# Expected: Reason: OOMKilled

# Check memory usage
kubectl top pod <pod-name>
# Compare usage to limits

# Common causes:
# - Memory leak in application
# - Memory limit set too low
# - Sudden traffic spike
Fix: Increase resources.limits.memory, optimize application memory usage, or add HPA to handle load.
Scenario 4: Pending Pods
Symptom: Pod status is Pending. Never transitions to Running.
Diagnosis:
bash
# Check events
kubectl describe pod <pod-name> | grep -A 10 Events
# Look for: Insufficient cpu, Insufficient memory, FailedScheduling

# Check node resources
kubectl describe node
# Look for: Allocatable vs Requested resources

# Common causes:
# - Node has insufficient CPU/memory
# - No node matches node affinity/selector
# - Taint on node, no toleration on pod
# - PVC not bound (waiting for storage)
Fix: Reduce resource requests, add nodes, fix affinity/taints, or check PVC status.
Scenario 5: PVC Pending
Symptom: PVC status is Pending. Never binds to a PV.
Diagnosis:
bash
# Check PVC
kubectl get pvc
# Expected: STATUS = Pending

# Check events
kubectl describe pvc <pvc-name>
# Look for: no persistent volumes available, storage class not found

# Common causes:
# - No StorageClass defined
# - Storage provisioner not running
# - No available PVs (manual provisioning)
Fix: Ensure StorageClass exists and provisioner is running. In Minikube: minikube addons enable storage-provisioner.
Scenario 6: DNS Failure
Symptom: Pods cannot resolve service names. nslookup fails.
Diagnosis:
bash
# Test DNS from inside a pod
kubectl exec -it <pod-name> -- nslookup kubernetes.default
# Expected: IP address of kubernetes service

# Check CoreDNS pods
kubectl get pods -n kube-system -l k8s-app=kube-dns
# Expected: All Running

# Check CoreDNS logs
kubectl logs -n kube-system -l k8s-app=kube-dns

# Common causes:
# - CoreDNS not running
# - NetworkPolicy blocking DNS (UDP/TCP port 53)
# - CNI plugin misconfigured
Fix: Restart CoreDNS. Check NetworkPolicy for port 53. Verify CNI is running.
Scenario 7: Ingress Failure
Symptom: Cannot access application via Ingress. 502 Bad Gateway or 404 Not Found.
Diagnosis:
bash
# Check Ingress
kubectl get ingress
# Expected: HOSTS, ADDRESS populated

# Check Ingress Controller
kubectl get pods -n ingress-nginx
# Expected: Controller Running

# Check backend Service
kubectl get svc <backend-service>
# Expected: Endpoints show pod IPs

# Check controller logs
kubectl logs -n ingress-nginx deployment/ingress-nginx-controller

# Common causes:
# - Ingress Controller not running
# - Backend Service has no endpoints (no pods matching selector)
# - Wrong Service port in Ingress
# - TLS certificate issue
Fix: Ensure controller is running. Verify Service endpoints. Check port numbers. Verify TLS Secret exists.
Scenario 8: NetworkPolicy Blocking
Symptom: Pods cannot communicate. Connections timeout or are refused.
Diagnosis:
bash
# Test connectivity
kubectl exec -it <pod-a> -- wget -qO- http://<pod-b-service>
# Expected: Connection refused or timeout

# Check NetworkPolicies
kubectl get networkpolicies
# Expected: Policies exist

# Check if default-deny is active
kubectl get networkpolicy default-deny-all
# If exists, traffic is blocked by default

# Common causes:
# - Default-deny policy active without allow rules
# - Allow rule missing required port
# - Allow rule selector does not match pod labels
Fix: Add allow rules for required traffic. Verify selectors match pod labels. Ensure DNS port (53) is allowed.
Scenario 9: RBAC Denial
Symptom: Pod or user gets Forbidden error when accessing Kubernetes API.
Diagnosis:
bash
# Test permissions
kubectl auth can-i get pods --as=system:serviceaccount:<namespace>:<sa-name>
# Expected: no

# Check Role
kubectl get role <role-name> -o yaml
# Verify resources and verbs

# Check RoleBinding
kubectl get rolebinding <binding-name> -o yaml
# Verify it references correct Role and ServiceAccount

# Common causes:
# - Role missing required resource/verb
# - RoleBinding references wrong ServiceAccount
# - Using Role instead of ClusterRole for cluster-scoped resources
Fix: Add missing permissions to Role. Verify RoleBinding references. Use ClusterRole for cluster-scoped resources.
Approach
For each scenario, intentionally break the system
Practice the diagnosis steps (timed, under pressure)
Apply the fix and verify
Document the scenario in a runbook
Repeat until diagnosis is muscle memory
Tools Used
kubectl — all troubleshooting commands
busybox — connectivity testing (wget, nslookup)
Prometheus/Grafana — correlating metrics with issues
Verify
bash
# Can diagnose each scenario in < 5 minutes
# Can fix each scenario without looking at docs
# Runbooks exist for all 9 scenarios
ls phases/phase-25-mock-interview/troubleshooting/
# Expected: crashloopbackoff.md, imagepullbackoff.md, etc.
Interview Questions
Q1: You get paged at 3 AM: "Site is down." What is your first command?
kubectl get pods -A. This tells me immediately: Are pods running? Are any CrashLoopBackOff? Are any Pending? From there, I drill down: kubectl describe on problematic pods, kubectl logs for errors, kubectl get events for cluster-wide issues. The key is systematic observation before jumping to conclusions.
Q2: A pod is OOMKilled repeatedly. Do you increase the limit or fix the leak?
Both. First, increase the limit to stop the immediate bleeding (get the service running). Then, investigate the root cause: check application memory profiling, look for memory leaks in logs, review recent code changes. Increasing limits without fixing the leak just delays the problem and wastes money. Document both the fix and the follow-up investigation.
Q3: How do you prevent issues from reaching production?
Defense in depth: (1) CI pipeline with tests and scans. (2) Code review with infrastructure review. (3) Staging environment that mirrors production. (4) Canary deployments to catch issues with limited blast radius. (5) Monitoring and alerting to detect issues fast. (6) Runbooks so anyone can fix common issues. (7) Post-mortems after incidents to prevent recurrence.

**Common Causes:**
- No StorageClass defined
- Storage provisioner not running
- No available PVs (manual provisioning)

**Fix:** Ensure StorageClass exists and provisioner is running.  
In Minikube: `minikube addons enable storage-provisioner`

---

## Scenario 6 — DNS Failure

**Symptom:** Pods cannot resolve service names. `nslookup` fails.

```bash
# Test DNS from inside a pod
kubectl exec -it <pod-name> -- nslookup kubernetes.default
# Expected: IP address of kubernetes service

# Check CoreDNS pods
kubectl get pods -n kube-system -l k8s-app=kube-dns
# Expected: All Running

# Check CoreDNS logs
kubectl logs -n kube-system -l k8s-app=kube-dns
```

**Common Causes:**
- CoreDNS not running
- NetworkPolicy blocking DNS (UDP/TCP port 53)
- CNI plugin misconfigured

**Fix:** Restart CoreDNS. Check NetworkPolicy for port 53. Verify CNI is running.

---

## Scenario 7 — Ingress Failure

**Symptom:** Cannot access application via Ingress. `502 Bad Gateway` or `404 Not Found`.

```bash
# Check Ingress
kubectl get ingress
# Expected: HOSTS, ADDRESS populated

# Check Ingress Controller
kubectl get pods -n ingress-nginx
# Expected: Controller Running

# Check backend Service
kubectl get svc <backend-service>
# Expected: Endpoints show pod IPs

# Check controller logs
kubectl logs -n ingress-nginx deployment/ingress-nginx-controller
```

**Common Causes:**
- Ingress Controller not running
- Backend Service has no endpoints (no pods matching selector)
- Wrong Service port in Ingress
- TLS certificate issue

**Fix:** Ensure controller is running. Verify Service endpoints. Check port numbers. Verify TLS Secret exists.

---

## Scenario 8 — NetworkPolicy Blocking

**Symptom:** Pods cannot communicate. Connections timeout or are refused.

```bash
# Test connectivity
kubectl exec -it <pod-a> -- wget -qO- http://<pod-b-service>
# Expected: Connection refused or timeout

# Check NetworkPolicies
kubectl get networkpolicies

# Check if default-deny is active
kubectl get networkpolicy default-deny-all
# If exists, traffic is blocked by default
```

**Common Causes:**
- Default-deny policy active without allow rules
- Allow rule missing required port
- Allow rule selector does not match pod labels

**Fix:** Add allow rules for required traffic. Verify selectors match pod labels. Ensure DNS port (53) is allowed.

---

## Scenario 9 — RBAC Denial

**Symptom:** Pod or user gets `Forbidden` error when accessing Kubernetes API.

```bash
# Test permissions
kubectl auth can-i get pods --as=system:serviceaccount:<namespace>:<sa-name>
# Expected: no

# Check Role
kubectl get role <role-name> -o yaml
# Verify resources and verbs

# Check RoleBinding
kubectl get rolebinding <binding-name> -o yaml
# Verify it references correct Role and ServiceAccount
```

**Common Causes:**
- Role missing required resource/verb
- RoleBinding references wrong ServiceAccount
- Using `Role` instead of `ClusterRole` for cluster-scoped resources

**Fix:** Add missing permissions to Role. Verify RoleBinding references. Use ClusterRole for cluster-scoped resources.

---

## Approach

1. For each scenario, intentionally break the system
2. Practice the diagnosis steps (timed, under pressure)
3. Apply the fix and verify
4. Document the scenario in a runbook
5. Repeat until diagnosis is muscle memory

## Tools Used

- `kubectl` — all troubleshooting commands
- `busybox` — connectivity testing (`wget`, `nslookup`)
- Prometheus/Grafana — correlating metrics with issues

---

## Verify

```bash
# Can diagnose each scenario in < 5 minutes
# Can fix each scenario without looking at docs
# Runbooks exist for all 9 scenarios

ls phases/phase-25-mock-interview/troubleshooting/
# Expected: crashloopbackoff.md, imagepullbackoff.md, etc.
```

---

## Interview Questions

**Q1: You get paged at 3 AM: "Site is down." What is your first command?**

`kubectl get pods -A`. This tells me immediately: Are pods running? Are any CrashLoopBackOff? Are any Pending? From there, I drill down: `kubectl describe` on problematic pods, `kubectl logs` for errors, `kubectl get events` for cluster-wide issues. The key is systematic observation before jumping to conclusions.

---

**Q2: A pod is OOMKilled repeatedly. Do you increase the limit or fix the leak?**

Both. First, increase the limit to stop the immediate bleeding (get the service running). Then, investigate the root cause: check application memory profiling, look for memory leaks in logs, review recent code changes. Increasing limits without fixing the leak just delays the problem and wastes money. Document both the fix and the follow-up investigation.

---

**Q3: How do you prevent issues from reaching production?**

Defense in depth:
1. CI pipeline with tests and scans
2. Code review with infrastructure review
3. Staging environment that mirrors production
4. Canary deployments to catch issues with limited blast radius
5. Monitoring and alerting to detect issues fast
6. Runbooks so anyone can fix common issues
7. Post-mortems after incidents to prevent recurrence