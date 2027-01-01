# E-CommerceStore — Microservices on Amazon EKS

A full-stack MERN e-commerce application deployed to Amazon Elastic Kubernetes Service (EKS) using Terraform, Docker, Amazon ECR, GitHub Actions, Helm and Argo CD.

> **Project status:** The application is deployed to an AWS development environment. Core user journeys have been manually tested: registration, login, product browsing, adding items to the cart, cart operations and checkout. This is a portfolio/dev environment, not a claim of production certification.

[Repository](https://github.com/Taiwo17/E-CommerceStore) · **AWS Region:** `eu-north-1` · **EKS cluster:** `ecommerce-store-dev`

---

## Contents

- [Project overview](#project-overview)
- [Architecture](#architecture)
- [Technology stack](#technology-stack)
- [Application services](#application-services)
- [Repository structure](#repository-structure)
- [Local development](#local-development)
- [AWS infrastructure](#aws-infrastructure)
- [CI/CD and GitOps deployment](#cicd-and-gitops-deployment)
- [Deployment verification](#deployment-verification)
- [Functional test results](#functional-test-results)
- [Screenshots](#screenshots)
- [Security and operational notes](#security-and-operational-notes)
- [Known limitations and next steps](#known-limitations-and-next-steps)

## Project overview

The application is built as four Node.js/Express backend microservices and a React frontend. An NGINX API gateway routes browser traffic to the frontend and backend services. Each backend service owns its API responsibilities and connects to MongoDB using its configured connection string.

The DevOps implementation provisions the AWS environment with Terraform, builds and publishes six container images with GitHub Actions, stores images in ECR, deploys the application with a Helm chart, and uses Argo CD to continuously reconcile the release from Git.

### Project goals

- Containerise the frontend, gateway and four backend services.
- Provision repeatable AWS infrastructure using Terraform.
- Use GitHub OIDC for short-lived GitHub Actions access to AWS.
- Build and publish application images to Amazon ECR.
- Deploy workloads to EKS using Helm.
- Use Argo CD for GitOps-based deployment and reconciliation.
- Expose the application through an AWS Application Load Balancer (ALB).
- Validate the main application workflows through the deployed storefront.

## Architecture

### Application and deployment architecture

```mermaid
flowchart TB
    Browser[User browser] --> ALB[Internet-facing AWS ALB :80]
    ALB --> Ingress[Kubernetes Ingress]
    Ingress --> Gateway[NGINX API Gateway Service]
    Gateway --> Frontend[React frontend]
    Gateway --> User[User service :3001]
    Gateway --> Product[Product service :3002]
    Gateway --> Cart[Cart service :3003]
    Gateway --> Order[Order service :3004]

    User --> UserDB[(MongoDB)]
    Product --> ProductDB[(MongoDB)]
    Cart --> CartDB[(MongoDB)]
    Order --> OrderDB[(MongoDB)]

    Dev[Developer] --> GitHub[GitHub repository]
    GitHub --> Actions[GitHub Actions]
    Actions --> ECR[Amazon ECR: six image repositories]
    Actions -->|OIDC role assumption| IAM[AWS IAM role]
    GitHub -->|Helm chart and Argo CD Application| Argo[Argo CD on EKS]
    Argo -->|Sync and reconcile| EKS[Amazon EKS]
    ECR -->|Pull images| EKS
```

### Request flow

1. The browser opens the public ALB DNS hostname over HTTP port `80`.
2. The ALB forwards traffic to the Kubernetes Ingress target group (`ip` target type).
3. The Ingress sends traffic to the `gateway` Kubernetes Service on port `80`.
4. The gateway NGINX container listens on port `8080` and routes `/` to the frontend and API paths to the appropriate backend Service.
5. Backend services communicate with one another over Kubernetes DNS where required and connect to their configured MongoDB databases.

Only the gateway is exposed through the Ingress. The frontend and backend Kubernetes Services are `ClusterIP` services and are not individually exposed as public load balancers.

### Service ports

| Component | Kubernetes Service port | Container port | Responsibility |
|---|---:|---:|---|
| Frontend | 8080 | 8080 | Serves the React application through NGINX |
| Gateway | 80 | 8080 | Routes browser and API requests |
| User service | 3001 | 3001 | Authentication and user profiles |
| Product service | 3002 | 3002 | Product catalogue, categories and inventory |
| Cart service | 3003 | 3003 | Shopping cart operations |
| Order service | 3004 | 3004 | Orders and simulated payment processing |

## Technology stack

| Area | Technologies |
|---|---|
| Frontend | React 18, React Router, React Query, Context API, Axios, CSS3 |
| Backend | Node.js, Express.js, REST APIs |
| Database | MongoDB, Mongoose |
| Authentication | JSON Web Tokens (JWT) |
| Containers | Docker, Docker Compose |
| Cloud | AWS |
| Infrastructure as Code | Terraform |
| Kubernetes | Amazon EKS |
| Container registry | Amazon ECR |
| CI/CD | GitHub Actions |
| AWS CI authentication | GitHub OIDC and IAM role assumption |
| Kubernetes packaging | Helm |
| GitOps | Argo CD |
| Ingress | AWS Load Balancer Controller and ALB |

## Application services

### 1. User service — port 3001

- User registration and authentication.
- JWT generation and validation.
- Profile retrieval and updates.

Key routes:

| Method | Endpoint | Purpose |
|---|---|---|
| `POST` | `/api/auth/register` | Register a user |
| `POST` | `/api/auth/login` | Authenticate a user |
| `GET` | `/api/auth/me` | Retrieve the authenticated user |
| `GET` | `/api/users/profile` | Retrieve user profile |
| `PUT` | `/api/users/profile` | Update user profile |

### 2. Product service — port 3002

- Product catalogue and category management.
- Product search, filtering and pagination.
- Inventory information.

Key routes:

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/api/products` | List and filter products |
| `GET` | `/api/products/:id` | Retrieve one product |
| `POST` | `/api/products` | Create a product (admin functionality) |
| `PUT` | `/api/products/:id` | Update a product (admin functionality) |
| `DELETE` | `/api/products/:id` | Soft-delete a product (admin functionality) |
| `GET` | `/api/categories` | List categories |
| `POST` | `/api/categories` | Create a category (admin functionality) |

### 3. Cart service — port 3003

- Add, update and remove cart items.
- Retrieve and clear a user's cart.
- Validate cart items against product information.

Key routes:

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/api/cart/:userId` | Retrieve a user's cart |
| `POST` | `/api/cart/:userId/items` | Add an item |
| `PUT` | `/api/cart/:userId/items/:productId` | Update an item |
| `DELETE` | `/api/cart/:userId/items/:productId` | Remove an item |
| `DELETE` | `/api/cart/:userId` | Clear the cart |
| `POST` | `/api/cart/:userId/validate` | Validate cart items |

### 4. Order service — port 3004

- Create and retrieve orders.
- Track order status.
- Simulate payment processing.

Key routes:

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/api/orders/user/:userId` | Retrieve a user's orders |
| `GET` | `/api/orders/:id` | Retrieve one order |
| `POST` | `/api/orders` | Create an order |
| `PUT` | `/api/orders/:id/status` | Update order status |
| `DELETE` | `/api/orders/:id` | Cancel an order |
| `POST` | `/api/payments/process` | Simulate payment processing |
| `POST` | `/api/payments/refund` | Simulate a refund |

> The payment workflow is a simulation. A real payment provider integration has not been established as part of the verified deployment.

## Repository structure

The following reflects the current repository layout. The `.github` directory is hidden by default in a normal `tree` listing, but it contains the GitHub Actions workflow.

```text
E-CommerceStore/
├── .github/
│   └── workflows/
│       └── ecommerce-ci-cd.yml
├── E-Commerce Store/
│   ├── Screenshot (243).png
│   ├── Screenshot (244).png
│   ├── Screenshot (245).png
│   ├── Screenshot (246).png
│   ├── Screenshot (247).png
│   └── Screenshot (248).png
├── backend/
│   ├── cart-service/
│   ├── order-service/
│   ├── product-service/
│   └── user-service/
├── deployments/
│   ├── argocd/
│   │   └── applications/
│   │       ├── aws-load-balancer-controller.yaml
│   │       └── ecommerce-store.yaml
│   └── helm/
│       └── ecommerce-store/
│           ├── Chart.yaml
│           ├── charts/
│           ├── templates/
│           └── values.yaml
├── frontend/
│   ├── public/
│   └── src/
├── infrastructure/
│   ├── bootstrap/terraform/
│   ├── environments/dev/
│   └── modules/
│       ├── ecr/
│       ├── eks/
│       ├── github-oidc/
│       └── vpc/
├── nginx/
│   ├── Dockerfile
│   └── nginx.conf
├── docker-compose.yml
├── LICENSE
└── README.md
```

The `E-Commerce Store/` directory contains the six application screenshots currently present in the repository. The Terraform state/plan files and `aws-debug.log` shown in local directory listings are intentionally not included in this tree; they should not be committed (see [Security and operational notes](#security-and-operational-notes)).

## Local development

### Prerequisites

- Node.js and npm versions compatible with the service `package.json` files.
- MongoDB (local or managed development instance).
- Docker and Docker Compose (if running the containerised local stack).

### Environment configuration

Create the environment files required by each service using the variable names expected by that service. Example values below are local-development examples only. Replace placeholders with your own development credentials and never commit real secrets.

`backend/user-service/.env`:

```dotenv
PORT=3001
MONGODB_URI=mongodb://localhost:27017/ecommerce_users
JWT_SECRET=replace-with-a-local-development-secret
```

`backend/product-service/.env`:

```dotenv
PORT=3002
MONGODB_URI=mongodb://localhost:27017/ecommerce_products
```

`backend/cart-service/.env`:

```dotenv
PORT=3003
MONGODB_URI=mongodb://localhost:27017/ecommerce_carts
PRODUCT_SERVICE_URL=http://localhost:3002
```

`backend/order-service/.env`:

```dotenv
PORT=3004
MONGODB_URI=mongodb://localhost:27017/ecommerce_orders
CART_SERVICE_URL=http://localhost:3003
PRODUCT_SERVICE_URL=http://localhost:3002
USER_SERVICE_URL=http://localhost:3001
```

The deployed frontend uses same-origin relative API paths through the gateway. Do not configure the browser to call Kubernetes-only service DNS names or container ports.

### Install dependencies

Install dependencies in the root and service directories according to the repository's package manifests. For example:

```bash
npm install
cd backend/user-service && npm install
cd ../product-service && npm install
cd ../cart-service && npm install
cd ../order-service && npm install
cd ../../frontend && npm install
```

### Run locally

Use the root development script if it is configured in the root `package.json`:

```bash
npm run dev
```

Otherwise, start each backend service and the frontend using the scripts defined in their respective `package.json` files. Local service ports are `3001` through `3004`; the frontend development server commonly uses port `3000`. Check the current package scripts before relying on these defaults.

## AWS infrastructure

Terraform provisions the development infrastructure in AWS region `eu-north-1`.

The implemented infrastructure includes:

- VPC networking, subnets, routing and internet/NAT connectivity.
- Amazon EKS cluster `ecommerce-store-dev`.
- EKS managed node group `ecommerce-store-dev-nodes`.
- Amazon ECR repositories for the six application images.
- IAM role and GitHub OIDC trust for GitHub Actions to publish images.
- EKS support resources and IAM integrations required by the cluster and AWS Load Balancer Controller.

At the last verified infrastructure check, the managed node group's desired capacity was three `t3.small` nodes. Terraform `plan` reported no changes against the configuration and state at that time. Re-run a plan before making infrastructure changes; do not assume the environment has remained unchanged.

Terraform working directory:

```bash
cd infrastructure/environments/dev
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan
```

Review the plan before considering any `terraform apply`. This repository's AWS resources can incur costs, including EKS, EC2, NAT Gateway, ECR storage and ALB charges.

## CI/CD and GitOps deployment

### Image build and publication

The GitHub Actions workflow is `.github/workflows/ecommerce-ci-cd.yml`.

The established workflow behavior is:

1. Pull requests targeting `main` run build validation for the application images.
2. A push to `main` triggers image publication to the six ECR repositories.
3. GitHub Actions assumes the AWS publishing role using OIDC; long-lived AWS access keys are not required in the workflow.
4. Images are tagged using the commit SHA and workflow run attempt, providing traceability.

The six ECR repositories are:

- `ecommerce-store-dev/ecommerce-frontend`
- `ecommerce-store-dev/ecommerce-gateway`
- `ecommerce-store-dev/ecommerce-user-service`
- `ecommerce-store-dev/ecommerce-product-service`
- `ecommerce-store-dev/ecommerce-cart-service`
- `ecommerce-store-dev/ecommerce-order-service`

### Helm deployment

The Helm chart is located at:

```text
deployments/helm/ecommerce-store
```

It defines the six workloads, Services, probes, security contexts and the ALB Ingress configuration.

### Argo CD

The Argo CD Application manifest is:

```text
deployments/argocd/applications/ecommerce-store.yaml
```

The Application tracks the `main` branch and deploys the Helm chart from `deployments/helm/ecommerce-store` into the `ecommerce-store` namespace. The Application uses automated sync, pruning and self-healing.

When the Argo CD Application manifest itself changes, apply the updated Application resource after the change has been merged to `main`:

```bash
kubectl apply -f deployments/argocd/applications/ecommerce-store.yaml
```

Image tags are currently updated deliberately in the Argo CD Application manifest when a published build is intended for deployment. This preserves explicit release control. A feature-branch push alone does not publish images under the established workflow; merge the approved PR to `main` and verify the publishing run before referencing its tag.

### Kubernetes Secret

The application consumes a Kubernetes Secret named `ecommerce-store-secrets` in the `ecommerce-store` namespace. It is provisioned separately from the Helm chart using a local, gitignored `.env` file. The Secret includes the MongoDB connection strings and JWT secret required by the backend services.

Do not commit the `.env` file, Secret values, database credentials, JWT secrets, tokens or unredacted secret manifests. Argo CD does not manage this separately provisioned Secret in the current design; ensure it is recreated securely when building a new environment.

## Deployment verification

Use these commands to inspect the deployed application. They are read-only checks.

```bash
# EKS nodes
kubectl get nodes -o wide

# Argo CD applications
kubectl get applications -n argocd

# Workloads and Services
kubectl get deployments,pods,services -n ecommerce-store -o wide

# Ingress and public ALB hostname
kubectl get ingress -n ecommerce-store

# Service endpoints
kubectl get endpointslices -n ecommerce-store

# Recent gateway logs
kubectl logs deployment/gateway -n ecommerce-store --tail=100
```

The public endpoint is the ALB hostname shown by `kubectl get ingress -n ecommerce-store`. The hostname may change if the Ingress/ALB is recreated; use the current output rather than copying an old address from this README.

Check the gateway health endpoint using the current ALB hostname:

```bash
curl -i http://<ALB-DNS-NAME>/health/live
```

Expected result is HTTP `200 OK` with the gateway's health response.

## Functional test results

The following user-facing checks were confirmed against the deployed development environment on 30 December 2026:

| Test | Result | Notes |
|---|---|---|
| Storefront page | Passed | Loaded through the public ALB hostname. |
| User registration | Passed | Test registration completed. |
| User login | Passed | Login completed successfully. |
| Product listing | Passed | Worked after refreshing without the stale browser cache. |
| Product API | Passed | The public trailing-slash products request returned `HTTP 200 OK` and product JSON. |
| Categories API | Passed | Browser request to `/api/categories` returned `HTTP 200 OK`. |
| Add to cart | Passed | User confirmed successful add-to-cart behavior. |
| Cart operations | Passed | User confirmed cart functionality. |
| Checkout | Passed | User confirmed checkout completed successfully. |

### Product page cache issue and resolution

During browser testing, product and category requests initially used a stale URL containing `:8080` and timed out/canceled. The frontend's `api.js` uses relative same-origin API paths; the frontend and gateway containers listening internally on port `8080` is expected, while the public ALB is accessed on port `80`.

A hard refresh with **Disable cache** selected in Chrome Developer Tools caused the browser to load the current frontend bundle. The category request then used the ALB hostname without `:8080` and returned `200 OK`. A terminal request to the exact trailing-slash product endpoint also returned `200 OK` with product data. This issue was resolved by refreshing stale browser assets; no additional Kubernetes routing change was required.

Disabling cache is not required for normal use. It was only a diagnostic step. For a future frontend release, consider setting cache headers so `index.html` is revalidated while fingerprinted assets can be cached efficiently. Validate the generated asset naming before changing NGINX cache rules.

## Screenshots

The six screenshots already present in the repository are stored in `Ecomm-Srcn/`. The links below use the existing filenames, so GitHub can render the images directly without renaming or moving them.

> The original filenames are retained. The image contents have not been identified from the directory listing alone, so the captions are neutral rather than assigning an unverified screen or workflow to a particular image.

### Application screenshots

![Backend List](Ecomm-Srcn/application-scrn/backend-list.png)
![Cart Connected](Ecomm-Srcn/application-scrn/cart-connected.png)
![Create Category](Ecomm-Srcn/application-scrn/create-category.png)
![Create Category](Ecomm-Srcn/application-scrn/get-product-localhost.png)
![Create Category](Ecomm-Srcn/application-scrn/github-action-succ.png)
![Create Category](Ecomm-Srcn/application-scrn/github-action-workflow.png)
![Create Category](Ecomm-Srcn/application-scrn/mongodb-atlas.png)
![Create Category](Ecomm-Srcn/application-scrn/navigate-backend.png)



For a stronger portfolio presentation, replace the generic alt text with accurate descriptions after checking what each image shows. If you later capture AWS, GitHub Actions, ECR, Argo CD or Kubernetes evidence, add those genuine screenshots in a dedicated folder such as `docs/screenshots/` and reference them here.

## Security and operational notes

- **Secrets:** Keep `.env` files and credentials out of Git. Rotate any credential that is accidentally exposed.
- **Terraform artifacts and debug logs:** The supplied directory listing includes `infrastructure/bootstrap/terraform/terraform.tfstate`, `infrastructure/environments/dev/tfplan` and `aws-debug.log`. Do not commit these files. Terraform state and saved plans can expose infrastructure details and sensitive values; debug logs can contain request or environment details. Keep state in the configured remote backend, add local state/plan/log paths to `.gitignore`, and check whether any of these files are already tracked before taking action. If a sensitive file was committed or pushed, treat it as exposed and assess whether credentials or secrets need rotation.
- **GitHub OIDC:** Keep the IAM trust policy scoped to the intended GitHub repository and branch/ref. Avoid long-lived AWS credentials in GitHub secrets where OIDC is already configured.
- **Kubernetes exposure:** Keep backend Services internal (`ClusterIP`) and expose the gateway through the Ingress.
- **Container security:** The workloads use non-root container settings and Kubernetes security contexts. Review image and pod settings whenever Dockerfiles or chart templates change.
- **Kubernetes API access:** Keep public EKS endpoint CIDRs restricted to trusted administrator IPs where public access is enabled.
- **Image tags:** Use immutable commit/run-based tags and deploy the exact tag published by the successful workflow.
- **HTTPS:** The verified ALB endpoint is HTTP-only. A domain and ACM certificate are still required to configure HTTPS.
- **Monitoring:** A full Prometheus/Grafana monitoring setup is a recommended next phase; do not interpret Kubernetes readiness probes as full observability.
- **Cost:** EKS, EC2 nodes, NAT Gateway, ECR storage and ALB resources incur costs. Review and tear down the development environment when it is not needed, following the project's Terraform dependency and state procedures.

## Known limitations and next steps

The following work is not claimed as completed in this project snapshot:

1. Add and validate Prometheus/Grafana monitoring and alerting.
2. Configure HTTPS with a domain and ACM certificate.
3. Review and test Kubernetes NetworkPolicies and least-privilege RBAC.
4. Validate HPA and node autoscaling behavior under measured load.
5. Test rollback and recovery procedures, including a controlled failed deployment.
6. Review frontend cache-control behavior for future releases.
7. Capture and add the real screenshots listed above.
8. Perform a final AWS cost review and document safe teardown/recreation steps.

## Contributing

1. Create a feature branch.
2. Make a focused change.
3. Run the relevant local tests and validation.
4. Review `git diff` and stage only the intended files.
5. Push the feature branch and open a pull request to `main`.
6. Wait for the required CI checks and manually merge the approved PR.
7. For image changes, verify the `main`-branch ECR publishing workflow and update the Argo CD image tag when ready to deploy.
8. Verify Argo CD, Pods, Services and the application after deployment.

Avoid staging unrelated working-tree changes with `git add .`.

## License

This project is licensed under the MIT License, as stated in the application repository. See the repository's `LICENSE` file for the exact terms.