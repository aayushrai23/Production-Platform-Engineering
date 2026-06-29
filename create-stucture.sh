#!/bin/bash
# Production-Platform-Engineering — Complete Folder Structure Setup
# Run this from the repo root

# =============================================================================
# ROOT LEVEL FILES
# =============================================================================
touch README.md PHASES.md .gitignore Makefile

# =============================================================================
# APPLICATIONS (upstream — read-only reference)
# =============================================================================
mkdir -p applications/online-boutique/upstream

# =============================================================================
# PHASES — All 25 phases with their folders
# =============================================================================

# Phase 00 — Project Setup
mkdir -p phases/phase-00-project-setup
touch phases/phase-00-project-setup/README.md

# Phase 01 — Application Understanding
mkdir -p phases/phase-01-app-understanding/docs
touch phases/phase-01-app-understanding/README.md
touch phases/phase-01-app-understanding/docs/service-map.md
touch phases/phase-01-app-understanding/docs/communication-flow.md

# Phase 02 — Dockerfiles
mkdir -p phases/phase-02-dockerfiles/dockerfiles/frontend
mkdir -p phases/phase-02-dockerfiles/dockerfiles/cartservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/productcatalogservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/currencyservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/paymentservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/shippingservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/emailservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/checkoutservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/recommendationservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/adservice
mkdir -p phases/phase-02-dockerfiles/dockerfiles/loadgenerator
mkdir -p phases/phase-02-dockerfiles/trivy-reports
touch phases/phase-02-dockerfiles/README.md
touch phases/phase-02-dockerfiles/dockerfiles/frontend/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/cartservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/productcatalogservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/currencyservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/paymentservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/shippingservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/emailservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/checkoutservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/recommendationservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/adservice/Dockerfile
touch phases/phase-02-dockerfiles/dockerfiles/loadgenerator/Dockerfile
touch phases/phase-02-dockerfiles/trivy-reports/.gitkeep

# Phase 03 — DockerHub Push
mkdir -p phases/phase-03-dockerhub-push/scripts
touch phases/phase-03-dockerhub-push/README.md
touch phases/phase-03-dockerhub-push/scripts/build-all.sh
touch phases/phase-03-dockerhub-push/scripts/push-all.sh

# Phase 04 — Minikube Setup
mkdir -p phases/phase-04-minikube-setup/docs
touch phases/phase-04-minikube-setup/README.md
touch phases/phase-04-minikube-setup/docs/cluster-architecture.md

# Phase 05 — First Pod
mkdir -p phases/phase-05-first-pod/manifests
touch phases/phase-05-first-pod/README.md
touch phases/phase-05-first-pod/manifests/pod.yaml

# Phase 06 — Deployments
mkdir -p phases/phase-06-deployments/manifests
touch phases/phase-06-deployments/README.md
touch phases/phase-06-deployments/manifests/.gitkeep

# Phase 07 — Services & Networking
mkdir -p phases/phase-07-services-networking/manifests
touch phases/phase-07-services-networking/README.md
touch phases/phase-07-services-networking/manifests/.gitkeep

# Phase 08 — ConfigMaps & Secrets
mkdir -p phases/phase-08-configmaps-secrets/manifests
touch phases/phase-08-configmaps-secrets/README.md
touch phases/phase-08-configmaps-secrets/manifests/.gitkeep

# Phase 09 — StatefulSets
mkdir -p phases/phase-09-statefulsets/manifests/postgresql
mkdir -p phases/phase-09-statefulsets/manifests/redis
mkdir -p phases/phase-09-statefulsets/manifests/rabbitmq
touch phases/phase-09-statefulsets/README.md
touch phases/phase-09-statefulsets/manifests/postgresql/.gitkeep
touch phases/phase-09-statefulsets/manifests/redis/.gitkeep
touch phases/phase-09-statefulsets/manifests/rabbitmq/.gitkeep

# Phase 10 — Ingress
mkdir -p phases/phase-10-ingress/manifests
touch phases/phase-10-ingress/README.md
touch phases/phase-10-ingress/manifests/.gitkeep

# Phase 11 — Full App Running
mkdir -p phases/phase-11-full-app/manifests/00-namespaces
mkdir -p phases/phase-11-full-app/manifests/01-configmaps
mkdir -p phases/phase-11-full-app/manifests/02-secrets
mkdir -p phases/phase-11-full-app/manifests/03-storage
mkdir -p phases/phase-11-full-app/manifests/04-deployments
mkdir -p phases/phase-11-full-app/manifests/05-services
mkdir -p phases/phase-11-full-app/manifests/06-ingress
touch phases/phase-11-full-app/README.md
touch phases/phase-11-full-app/manifests/00-namespaces/.gitkeep
touch phases/phase-11-full-app/manifests/01-configmaps/.gitkeep
touch phases/phase-11-full-app/manifests/02-secrets/.gitkeep
touch phases/phase-11-full-app/manifests/03-storage/.gitkeep
touch phases/phase-11-full-app/manifests/04-deployments/.gitkeep
touch phases/phase-11-full-app/manifests/05-services/.gitkeep
touch phases/phase-11-full-app/manifests/06-ingress/.gitkeep

# Phase 12 — RBAC & Security
mkdir -p phases/phase-12-rbac-security/manifests
touch phases/phase-12-rbac-security/README.md
touch phases/phase-12-rbac-security/manifests/.gitkeep

# Phase 13 — Autoscaling
mkdir -p phases/phase-13-autoscaling/manifests
touch phases/phase-13-autoscaling/README.md
touch phases/phase-13-autoscaling/manifests/.gitkeep

# Phase 14 — Network Policies
mkdir -p phases/phase-14-network-policies/manifests
touch phases/phase-14-network-policies/README.md
touch phases/phase-14-network-policies/manifests/.gitkeep

# Phase 15 — Scheduling
mkdir -p phases/phase-15-scheduling/manifests
touch phases/phase-15-scheduling/README.md
touch phases/phase-15-scheduling/manifests/.gitkeep

# Phase 16 — Prometheus + Grafana
mkdir -p phases/phase-16-prometheus-grafana/manifests
touch phases/phase-16-prometheus-grafana/README.md
touch phases/phase-16-prometheus-grafana/manifests/.gitkeep

# Phase 17 — Loki + Promtail
mkdir -p phases/phase-17-loki-promtail/manifests
touch phases/phase-17-loki-promtail/README.md
touch phases/phase-17-loki-promtail/manifests/.gitkeep

# Phase 18 — AlertManager
mkdir -p phases/phase-18-alertmanager/manifests
touch phases/phase-18-alertmanager/README.md
touch phases/phase-18-alertmanager/manifests/.gitkeep

# Phase 19 — Helm Basics
mkdir -p phases/phase-19-helm-basics/charts
touch phases/phase-19-helm-basics/README.md
touch phases/phase-19-helm-basics/charts/.gitkeep

# Phase 20 — Helm Advanced
mkdir -p phases/phase-20-helm-advanced/charts/online-boutique/templates
touch phases/phase-20-helm-advanced/README.md
touch phases/phase-20-helm-advanced/charts/online-boutique/Chart.yaml
touch phases/phase-20-helm-advanced/charts/online-boutique/values.yaml
touch phases/phase-20-helm-advanced/charts/online-boutique/values-staging.yaml
touch phases/phase-20-helm-advanced/charts/online-boutique/values-prod.yaml
touch phases/phase-20-helm-advanced/charts/online-boutique/templates/.gitkeep

# Phase 21 — CI/CD Build + Push
mkdir -p phases/phase-21-cicd-build-push/workflows
touch phases/phase-21-cicd-build-push/README.md
touch phases/phase-21-cicd-build-push/workflows/build-and-push.yml

# Phase 22 — CI/CD Deploy
mkdir -p phases/phase-22-cicd-deploy/workflows
touch phases/phase-22-cicd-deploy/README.md
touch phases/phase-22-cicd-deploy/workflows/deploy.yml

# Phase 23 — Deployment Strategies
mkdir -p phases/phase-23-deployment-strategies/manifests/blue-green
mkdir -p phases/phase-23-deployment-strategies/manifests/canary
touch phases/phase-23-deployment-strategies/README.md
touch phases/phase-23-deployment-strategies/manifests/blue-green/.gitkeep
touch phases/phase-23-deployment-strategies/manifests/canary/.gitkeep

# Phase 24 — Documentation
mkdir -p phases/phase-24-documentation
touch phases/phase-24-documentation/README.md

# Phase 25 — Mock Interview + Troubleshooting
mkdir -p phases/phase-25-mock-interview/troubleshooting
touch phases/phase-25-mock-interview/README.md
touch phases/phase-25-mock-interview/troubleshooting/crashloopbackoff.md
touch phases/phase-25-mock-interview/troubleshooting/imagepullbackoff.md
touch phases/phase-25-mock-interview/troubleshooting/oomkilled.md
touch phases/phase-25-mock-interview/troubleshooting/pending-pods.md
touch phases/phase-25-mock-interview/troubleshooting/pvc-pending.md
touch phases/phase-25-mock-interview/troubleshooting/dns-failure.md
touch phases/phase-25-mock-interview/troubleshooting/ingress-failure.md
touch phases/phase-25-mock-interview/troubleshooting/networkpolicy-blocking.md
touch phases/phase-25-mock-interview/troubleshooting/rbac-denial.md

echo "✅ Complete folder structure created successfully!"
echo ""
echo "Run 'tree -L 4' to verify the structure."
