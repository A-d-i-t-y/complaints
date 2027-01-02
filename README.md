# Hostel Complaints: DevOps project

A small 3-tier app (Nginx frontend, Node.js/Express API, PostgreSQL) used to practise an end-to-end DevOps workflow.

## Architecture

```
GitHub Actions ── lint, test, build, Trivy ──> ECR ──> ECS Fargate (optional deploy)
      │  (OIDC, no stored AWS keys)
      └── Terraform plan on PR, apply on merge (base stack)

AWS (ap-south-1):  ALB ──> ECS task [nginx + api] ──> RDS PostgreSQL (private subnets)

Local Kubernetes (minikube):
  Git (k8s/) ──> Argo CD ──> web ──> api (3 replicas) ──> Postgres StatefulSet
  Prometheus ──> api /metrics ──> Grafana
```

## What is in the repo

| Path | Contents |
|---|---|
| `app/` | Frontend and backend, each with its Dockerfile |
| `.github/workflows/ci.yml` | Lint, test (Node 22 and 24), build, scan, push to ECR, deploy to ECS |
| `.github/workflows/terraform.yml` | Validate, plan on PR, apply on merge |
| `terraform/bootstrap` | S3 bucket for Terraform state |
| `terraform/base` | VPC, ECR, IAM, GitHub OIDC, S3 + CloudFront |
| `terraform/app` | ALB, ECS Fargate, RDS (created only when needed) |
| `k8s/`, `argocd/` | Manifests and the GitOps application |
| `monitoring/` | Prometheus, Grafana and a dashboard |
| `scripts/` | Postgres backup with rotation, and a restore test |
| `terraform-lab/` | Earlier practice code, kept for reference |

## Run locally

```bash
docker compose up -d --build
# open http://localhost:3001
```

## Kubernetes

```bash
docker build -t hostel-api:k8s2 --target prod app/backend
docker build -t hostel-web:k8s --target prod app/frontend
minikube -p hostel image load hostel-api:k8s2
minikube -p hostel image load hostel-web:k8s

kubectl apply -f k8s/00-namespace.yaml
kubectl -n hostel create secret generic hostel-db \
  --from-literal=POSTGRES_PASSWORD=<password> \
  --from-literal=DATABASE_URL=postgresql://postgres:<password>@db:5432/complaints
kubectl apply -f k8s/
kubectl -n hostel port-forward svc/web 18080:8080
```

For GitOps, install Argo CD and run `kubectl apply -f argocd/application.yaml`.

Monitoring:

```bash
kubectl apply -f monitoring/prometheus.yaml
kubectl -n monitoring create secret generic grafana-admin --from-literal=password=<password>
kubectl apply -f monitoring/grafana.yaml
# then import monitoring/hostel-dashboard.json in Grafana
```

## AWS

The app stack costs money while it runs, so destroy it after each session.

```bash
cd terraform/app
terraform init
terraform apply     # needs image_tag and allowed_cidr in terraform.tfvars
terraform destroy
```

Set the repository variable `DEPLOY_ENABLED` to `true` only while the stack is up.

## Security choices

- GitHub Actions uses OIDC roles instead of access keys
- The database is in private subnets; passwords are not committed
- Production images run as a non-root user (API) and are built from scanned Dockerfiles
- Applying infrastructure uses a separate role tied to a GitHub environment

## Known limitations

- CloudFront is waiting for AWS account verification
- CI scans one build and pushes a second build; the pushed image itself should be scanned
- The ECS setup uses public subnets for tasks (no NAT gateway) and HTTP only, to keep costs low
- One environment (dev) only
