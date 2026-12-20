# WSB Pizzeria – Terraform (IaC) & Kubernetes (Task 3)

Author: Ilker Erdogan

Live demo (Task 2, Render): https://pizzawsb-app-9i2d.onrender.com

```
PizzaWSB/
├── app.py, templates/        Flask 3-tier app (CRUD REST API, /health)
├── Dockerfile, .dockerignore container image
├── docker-compose.yml        one-command local stack
├── .github/workflows/        CI/CD: build -> GHCR -> Render deploy hook
├── terraform/                Part 1 - Render infrastructure as code
│   ├── providers.tf          render-oss/render provider
│   ├── variables.tf          input variables (secrets marked sensitive)
│   ├── main.tf               render_postgres + render_web_service (image from GHCR)
│   ├── outputs.tf            service URL, IDs, connection strings (sensitive)
│   └── terraform.tfvars.example   template - real terraform.tfvars is NOT committed
└── k8s/                      Part 2 - Kubernetes manifests
    ├── db-secret.yaml        DB credentials as a Secret
    ├── db-deployment.yaml    PostgreSQL Deployment + ClusterIP Service (internal only)
    ├── app-deployment.yaml   App Deployment (probes, RollingUpdate) + LoadBalancer/NodePort 30500
    └── experiments.sh        self-healing, rolling update, horizontal scaling, events
```

## Part 1 – Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # fill in API key, owner id, image_url
terraform init
terraform validate
terraform plan
terraform apply
terraform output service_url
# in-place update (e.g. db_instance_name = "wsbpizza-pgdb3" in terraform.tfvars)
terraform plan      # in-place update: nothing to add or destroy
terraform apply
terraform destroy
```

## Part 2 – Kubernetes (Killercoda / Docker Desktop)

```bash
git clone https://github.com/<user>/PizzaWSB.git && cd PizzaWSB
kubectl apply -f k8s/
kubectl get all
bash k8s/experiments.sh
```

App URL: Docker Desktop → http://localhost · Killercoda → Traffic / Ports → port **30500**.
