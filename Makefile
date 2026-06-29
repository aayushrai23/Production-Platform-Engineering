# Production-Platform-Engineering — Makefile
# Common commands for building, scanning, pushing, and deploying

# =============================================================================
# VARIABLES
# =============================================================================

REGISTRY  := aayushrai
APP       := online-boutique
VERSION   := v1.0.0

# All 11 services
SERVICES  := frontend              cartservice              productcatalogservice              currencyservice              paymentservice              shippingservice              emailservice              checkoutservice              recommendationservice              adservice              loadgenerator

# =============================================================================
# HELP
# =============================================================================

.PHONY: help
help: ## Print all available targets with descriptions
	@echo "Production-Platform-Engineering — Available Commands"
	@echo "====================================================="
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | 		awk 'BEGIN {FS = ":.*?## "}; {printf "  %-20s %s\n", $$1, $$2}'

# =============================================================================
# BUILD
# =============================================================================

.PHONY: build-all
build-all: ## Build all Docker images locally
	@echo "Building all $(APP) images..."
	@for svc in $(SERVICES); do 		echo "  → Building $(REGISTRY)/$(APP)-$$svc:$(VERSION)"; 		docker build 			-t $(REGISTRY)/$(APP)-$$svc:$(VERSION) 			-f phases/phase-02-dockerfiles/dockerfiles/$$svc/Dockerfile 			applications/online-boutique/upstream/src/$$svc/; 	done
	@echo "✅ All images built successfully"

.PHONY: build
build: ## Build a single image (usage: make build svc=frontend)
	@if [ -z "$(svc)" ]; then 		echo "Error: svc variable not set. Usage: make build svc=frontend"; 		exit 1; 	fi
	@echo "Building $(REGISTRY)/$(APP)-$(svc):$(VERSION)..."
	@docker build 		-t $(REGISTRY)/$(APP)-$(svc):$(VERSION) 		-f phases/phase-02-dockerfiles/dockerfiles/$(svc)/Dockerfile 		applications/online-boutique/upstream/src/$(svc)/
	@echo "✅ Image built: $(REGISTRY)/$(APP)-$(svc):$(VERSION)"

# =============================================================================
# PUSH
# =============================================================================

.PHONY: push-all
push-all: ## Push all images to DockerHub
	@echo "Pushing all images to DockerHub..."
	@for svc in $(SERVICES); do 		echo "  → Pushing $(REGISTRY)/$(APP)-$$svc:$(VERSION)"; 		docker push $(REGISTRY)/$(APP)-$$svc:$(VERSION); 	done
	@echo "✅ All images pushed successfully"

.PHONY: push
push: ## Push a single image (usage: make push svc=frontend)
	@if [ -z "$(svc)" ]; then 		echo "Error: svc variable not set. Usage: make push svc=frontend"; 		exit 1; 	fi
	@echo "Pushing $(REGISTRY)/$(APP)-$(svc):$(VERSION)..."
	@docker push $(REGISTRY)/$(APP)-$(svc):$(VERSION)
	@echo "✅ Image pushed: $(REGISTRY)/$(APP)-$(svc):$(VERSION)"

# =============================================================================
# SECURITY SCANNING
# =============================================================================

.PHONY: scan-all
scan-all: ## Trivy scan all images, save reports to trivy-reports/
	@echo "Scanning all images with Trivy..."
	@mkdir -p phases/phase-02-dockerfiles/trivy-reports
	@for svc in $(SERVICES); do 		echo "  → Scanning $(REGISTRY)/$(APP)-$$svc:$(VERSION)"; 		trivy image 			--severity HIGH,CRITICAL 			--format json 			--output phases/phase-02-dockerfiles/trivy-reports/$$svc-$(VERSION).json 			$(REGISTRY)/$(APP)-$$svc:$(VERSION) || true; 	done
	@echo "✅ Scan complete. Reports saved to phases/phase-02-dockerfiles/trivy-reports/"

.PHONY: scan
scan: ## Scan a single image (usage: make scan svc=frontend)
	@if [ -z "$(svc)" ]; then 		echo "Error: svc variable not set. Usage: make scan svc=frontend"; 		exit 1; 	fi
	@echo "Scanning $(REGISTRY)/$(APP)-$(svc):$(VERSION)..."
	@trivy image $(REGISTRY)/$(APP)-$(svc):$(VERSION)

# =============================================================================
# DEPLOY
# =============================================================================

.PHONY: deploy
deploy: ## Apply all K8s manifests in order (phase-11-full-app)
	@echo "Applying Kubernetes manifests..."
	@kubectl apply -f phases/phase-11-full-app/manifests/00-namespaces/
	@kubectl apply -f phases/phase-11-full-app/manifests/01-configmaps/
	@kubectl apply -f phases/phase-11-full-app/manifests/02-secrets/
	@kubectl apply -f phases/phase-11-full-app/manifests/03-storage/
	@kubectl apply -f phases/phase-11-full-app/manifests/04-deployments/
	@kubectl apply -f phases/phase-11-full-app/manifests/05-services/
	@kubectl apply -f phases/phase-11-full-app/manifests/06-ingress/
	@echo "✅ All manifests applied"

.PHONY: status
status: ## Check pod status across all namespaces
	@kubectl get pods -A

.PHONY: logs
logs: ## Stream logs from a service (usage: make logs svc=frontend)
	@if [ -z "$(svc)" ]; then 		echo "Error: svc variable not set. Usage: make logs svc=frontend"; 		exit 1; 	fi
	@kubectl logs -f -l app=$(svc) --all-containers=true

# =============================================================================
# CLEANUP
# =============================================================================

.PHONY: clean
 clean: ## Delete all K8s resources created by this project
	@echo "Deleting all Kubernetes resources..."
	@kubectl delete -f phases/phase-11-full-app/manifests/06-ingress/ || true
	@kubectl delete -f phases/phase-11-full-app/manifests/05-services/ || true
	@kubectl delete -f phases/phase-11-full-app/manifests/04-deployments/ || true
	@kubectl delete -f phases/phase-11-full-app/manifests/03-storage/ || true
	@kubectl delete -f phases/phase-11-full-app/manifests/02-secrets/ || true
	@kubectl delete -f phases/phase-11-full-app/manifests/01-configmaps/ || true
	@kubectl delete -f phases/phase-11-full-app/manifests/00-namespaces/ || true
	@echo "✅ All resources deleted"

# =============================================================================
# MINIKUBE
# =============================================================================

.PHONY: minikube-up
minikube-up: ## Start Minikube with 4 CPUs, 8GB RAM, docker driver
	@echo "Starting Minikube..."
	@minikube start 		--driver=docker 		--cpus=4 		--memory=8192 		--disk-size=20g 		--kubernetes-version=v1.30.0
	@minikube addons enable ingress
	@minikube addons enable metrics-server
	@echo "✅ Minikube is ready"

.PHONY: minikube-down
minikube-down: ## Stop and delete Minikube cluster
	@echo "Stopping and deleting Minikube..."
	@minikube stop || true
	@minikube delete || true
	@echo "✅ Minikube removed"

# =============================================================================
# UTILITY
# =============================================================================

.PHONY: port-forward
port-forward: ## Port-forward frontend for local access (usage: make port-forward svc=frontend port=8080)
	@if [ -z "$(svc)" ]; then svc=frontend; fi
	@if [ -z "$(port)" ]; then port=8080; fi
	@echo "Port-forwarding $(svc) to localhost:$(port)..."
	@kubectl port-forward svc/$(svc) $(port):80
