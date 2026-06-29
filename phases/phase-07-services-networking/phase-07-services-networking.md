Phase 7 — Services + Networking
Block
Kubernetes
What
Create Kubernetes Services to expose pods internally and externally, understand ClusterIP vs NodePort vs LoadBalancer, and verify DNS resolution works.
Why
Pods are ephemeral — their IPs change when they restart. Services provide stable IPs and DNS names so pods can find each other. Without Services, microservices cannot communicate.
Prerequisites
Phase 6 complete (Deployments running)
Understanding of TCP/IP ports and DNS
Concept Overview
plain
┌────────────────────────────────────────────────────────────┐
│                        Cluster                             │
│                                                            │
│   ┌─────────────┐         ┌─────────────┐                  │
│   │   Pod A     │◄────────┤  Service    │◄─── other pods   │
│   │ 10.244.1.5  │         │ 10.96.0.10  │     call via DNS │
│   └─────────────┘         └─────────────┘                  │
│   ┌─────────────┐              │                           │
│   │   Pod B     │◄─────────────┘                           │
│   │ 10.244.1.6  │                                          │
│   └─────────────┘                                          │
│                                                            │
│   Service DNS: my-service.namespace.svc.cluster.local      │
│   Service IP: stable (does not change)                     │
│   Pod IPs: ephemeral (change on restart)                   │
└────────────────────────────────────────────────────────────┘
Service types:
ClusterIP — Internal only. Default. Pods talk to each other via DNS.
NodePort — Exposes service on each node's IP at a static port. For dev/testing.
LoadBalancer — Provisions external load balancer (cloud only). For production external traffic.
ExternalName — Maps service to external DNS name. For third-party APIs.
Basic Syntax / Commands
bash
# Create a ClusterIP service imperatively
kubectl expose deployment nginx-deployment --port=80 --target-port=80 --type=ClusterIP

# Create a NodePort service
kubectl expose deployment nginx-deployment --port=80 --target-port=80 --type=NodePort

# List services
kubectl get svc

# Get service details
kubectl describe svc nginx-deployment

# Test DNS resolution from inside a pod
kubectl run -it --rm debug --image=busybox:1.28 --restart=Never -- nslookup nginx-deployment

# Delete service
kubectl delete svc nginx-deployment
service-clusterip.yaml
yaml
# service-clusterip.yaml — Internal service (default)
apiVersion: v1
kind: Service
metadata:
  name: nginx-service      # DNS name: nginx-service.default.svc.cluster.local
  labels:
    app: nginx
spec:
  type: ClusterIP          # Internal only. Other types: NodePort, LoadBalancer
  selector:                # Selects pods with these labels
    app: nginx             # Must match pod template labels in Deployment
  ports:
    - name: http           # Logical name for this port
      port: 80             # Port exposed by the Service (what other pods connect to)
      targetPort: 80       # Port on the container that receives traffic
      protocol: TCP        # Default. Can be TCP, UDP, SCTP
Every field explained:
spec.type: ClusterIP — Assigns an internal IP from the cluster's service CIDR. Only reachable from inside the cluster
spec.selector — Service finds pods by these labels. Must match Deployment.spec.template.metadata.labels
spec.ports[0].port — The port clients use. Other pods connect to nginx-service:80
spec.ports[0].targetPort — The port the container actually listens on. Can differ from port (e.g., Service:80 → Container:8080)
spec.ports[0].name — Optional but recommended. Used by Ingress, monitoring, and documentation
service-nodeport.yaml
yaml
# service-nodeport.yaml — Exposes service on each node's IP
apiVersion: v1
kind: Service
metadata:
  name: nginx-nodeport
spec:
  type: NodePort
  selector:
    app: nginx
  ports:
    - port: 80
      targetPort: 80
      nodePort: 30080    # Static port on each node (range: 30000-32767)
NodePort explained:
nodePort: 30080 — Every node in the cluster listens on this port
Access: http://<any-node-ip>:30080
In Minikube: minikube service nginx-nodeport --url gives the URL
Approach
Create a Deployment with 3 nginx replicas
Create a ClusterIP Service for it
Test internal access: run a busybox pod, wget the service DNS name
Create a NodePort Service
Access nginx from your browser via Minikube URL
Verify DNS resolution with nslookup
Clean up
Tools Used
kubectl — service management
busybox — DNS testing
Minikube — NodePort access
Verify
bash
# Service exists
kubectl get svc nginx-service
# Expected: TYPE = ClusterIP, CLUSTER-IP = 10.96.x.x

# DNS works
kubectl run -it --rm debug --image=busybox:1.28 --restart=Never -- wget -qO- http://nginx-service:80
# Expected: Welcome to nginx!

# Endpoints match pods
kubectl get endpoints nginx-service
# Expected: 3 IPs (one per pod)

# NodePort accessible
minikube service nginx-nodeport --url
# Expected: http://192.168.49.2:30080 (or similar)
Common Errors & Fixes
Table
Error	Cause	Fix
Connection refused to service	targetPort does not match container port	Verify container listens on targetPort. Check kubectl describe pod
no endpoints for service	selector labels do not match pod labels	Check kubectl get pods --show-labels and kubectl get svc -o yaml
DNS resolution fails	CoreDNS not running	`kubectl get pods -n kube-system	grep dns`
Interview Questions
Q1: What is the difference between port and targetPort in a Service?
port is what the Service exposes. Other pods connect to this port. targetPort is what the container actually listens on. They can differ — e.g., Service exposes port 80, but container listens on 8080. This is useful when you cannot change the container's port but want a standard port for clients.
Q2: Why do pod IPs change but Service IPs stay stable?
Pods are ephemeral — they are created and destroyed by ReplicaSets. Each new pod gets a new IP. Services are Kubernetes resources with stable IPs allocated from a reserved CIDR. The Service maintains a list of healthy pod IPs (endpoints) and load-balances traffic to them. When pods change, the Service updates its endpoints automatically.
Q3: When would you use NodePort vs LoadBalancer vs Ingress?
NodePort: development, quick testing, or when you do not have a cloud load balancer. LoadBalancer: production in cloud environments (AWS ELB, GCP LB). Ingress: production when you have multiple services and need HTTP routing, TLS termination, and path-based rules. Ingress is the most common production pattern.
