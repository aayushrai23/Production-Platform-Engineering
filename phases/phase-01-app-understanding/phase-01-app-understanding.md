# Phase 1 — Application Understanding

## 🎯 Foundation

### What

Analyze the **Online Boutique** source code to build a complete service dependency graph, identify **stateful vs. stateless** services, and document communication patterns **before writing any infrastructure code**.

### Why

You cannot design Kubernetes architecture without understanding the application.

Making incorrect architectural decisions can have serious consequences:

* Choosing the wrong **StatefulSet** can lead to data loss.
* Using the wrong **Service** type can expose internal APIs.
* Missing resource limits can cause node instability and crashes.

This phase prevents those mistakes by ensuring you understand how the application works before deploying it.

---

# Prerequisites

* Phase 0 completed (repository structure ready)
* Basic understanding of microservices
* Familiarity with HTTP vs. gRPC
* Basic knowledge of Redis (key-value store)

---

# Concept Overview

Before containerizing any service, answer these three questions for **every service**:

1. **What port does it listen on?**

   * Determines the Kubernetes **Service `targetPort`**.

2. **What environment variables does it read?**

   * Determines the required **ConfigMap** and **Secret** entries.

3. **What other services does it call?**

   * Determines the dependency graph and future **NetworkPolicy** rules.

## Service Communication Flow

```text
User → frontend:8080 (HTTP)
       ├── productcatalogservice:3550 (gRPC)
       ├── currencyservice:7000 (gRPC) ← Highest QPS
       ├── cartservice:7070 (gRPC)
       │      └── redis-cart:6379 (TCP)
       ├── recommendationservice:8080 (gRPC)
       │      └── productcatalogservice:3550
       ├── checkoutservice:5050 (gRPC)
       │      ├── cartservice:7070
       │      ├── productcatalogservice:3550
       │      ├── currencyservice:7000
       │      ├── shippingservice:50051
       │      ├── paymentservice:50051
       │      └── emailservice:5000
       ├── shippingservice:50051 (gRPC)
       └── adservice:9555 (gRPC)
```

---

# Basic Commands

## Find service dependencies

```bash
grep -r "SERVICE_ADDR" applications/online-boutique/upstream/src/
```

## Find application ports

```bash
grep -r "port\s*=" applications/online-boutique/upstream/src/ \
--include="*.go" \
--include="*.js" \
--include="*.py"
```

## List all services

```bash
ls applications/online-boutique/upstream/src/
```

---

# Implementation Approach

1. Read `frontend/main.go` to identify all downstream gRPC connections.
2. Read `checkoutservice/main.go` to understand the orchestration flow.
3. Read `cartservice/` to identify the Redis dependency.
4. Read `recommendationservice/` to identify the Product Catalog dependency.
5. Read `loadgenerator/locustfile.py` to understand traffic patterns.
6. Read the original `kubernetes-manifests.yaml` to extract:

   * Ports
   * Environment variables
   * Resource requests and limits
7. Build a complete **Service Map**.
8. Create a **Communication Flow Diagram**.
9. Classify every service as **Stateful** or **Stateless**.
10. Document findings in:

    * `docs/service-map.md`
    * `docs/communication-flow.md`

---

# Tools Used

| Tool           | Purpose                                                       |
| -------------- | ------------------------------------------------------------- |
| `grep`         | Search source code for dependencies and environment variables |
| `cat` / `less` | Read source files                                             |
| Text Editor    | Document findings                                             |

---

# Verification

## Verify the Service Map

```bash
cat phases/phase-01-app-understanding/docs/service-map.md | head -20
```

## Verify the Communication Flow

```bash
cat phases/phase-01-app-understanding/docs/communication-flow.md | head -20
```

## Knowledge Check

Without looking at your documentation, you should be able to answer:

| Question                                          | Expected Answer                |
| ------------------------------------------------- | ------------------------------ |
| Which service calls the most downstream services? | `checkoutservice` (6 services) |
| Which service maintains external state?           | `cartservice` (uses Redis)     |
| Which service is the only HTTP service?           | `frontend`                     |

---

# Common Errors & Fixes

| Error                                          | Cause                                             | Solution                                                                                                                                  |
| ---------------------------------------------- | ------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| Missing environment variables in documentation | Only inspected the main source file               | Search all `.go`, `.js`, and `.py` files for `os.Getenv`, `os.LookupEnv`, or `os.environ`                                                 |
| Incorrect port documented                      | Confused **container port** with **Service port** | Container Port = application listening port. Service Port = Kubernetes exposed port. They may differ (e.g., `emailservice`: 8080 → 5000). |
| Misidentified gRPC vs. HTTP                    | Assumed every service uses HTTP                   | `frontend` is HTTP (browser-facing). All backend services communicate using gRPC. Look for `grpc.Dial()` vs. `http.ListenAndServe()`.     |

---

# Interview Questions

## Q1. How do you decide between a Deployment and a StatefulSet?

Evaluate the service using these three criteria:

1. Does the application store data that must survive pod restarts?
2. Does it require a stable network identity (predictable pod names and persistent DNS)?
3. Can any replica handle any request interchangeably?

### Decision

* If **Yes** to **(1)** or **(2)** → Use a **StatefulSet**.
* If **Yes** to **(3)** → Use a **Deployment**.

### Example

| Service                  | Kubernetes Resource | Reason                              |
| ------------------------ | ------------------- | ----------------------------------- |
| `redis-cart`             | StatefulSet         | Stores persistent cart data         |
| All application services | Deployment          | Stateless and horizontally scalable |

---

## Q2. Why does the frontend use HTTP while internal services use gRPC?

Web browsers communicate over **HTTP**, making the frontend the application's edge service.

Backend services communicate using **gRPC** because it provides:

* Binary Protocol Buffers (smaller payloads)
* HTTP/2 support
* Lower latency
* Strongly typed APIs
* Built-in streaming capabilities

A common production pattern is:

```text
Browser
   │
 HTTP
   │
Frontend
   │
 gRPC
   │
Backend Services
```

---

## Q3. If `checkoutservice` fails, what is the blast radius?

Users will **not be able to complete purchases**, directly affecting revenue.

However, other functionality remains operational:

* ✅ Browse products
* ✅ View product details
* ✅ Add items to the cart
* ✅ Receive recommendations

Only the **checkout workflow** is impacted.

### Production Best Practices

* Run **3 or more replicas**.
* Configure a **Horizontal Pod Autoscaler (HPA)**.
* Implement **circuit breakers** and **retry policies**.
* Monitor latency and error rates with observability tooling.
