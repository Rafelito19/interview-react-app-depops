# InvestorFlow Pre-Interview DevOps Assignment

This repository demonstrates a GitHub Actions and Terraform architecture for building and promoting the InvestorFlow React application without deploying real Azure resources.

## Assignment coverage

- **Four environments:** DEV, QA, STG, and PRD
- **Azure-only future architecture:** Terraform includes a reusable Azure module, but Azure resources are disabled by default
- **DRY design:** reusable local deployment module, Terraform environment tfvars, and reusable GitHub PR validation
- **Static code scanning:** GitHub CodeQL
- **Pull Request validation:** tests, application build, dependency audit, Terraform formatting, and Terraform validation
- **Separate build and deploy workflows:** application is never rebuilt during deployment
- **Sequential promotion:** DEV → QA → STG → PRD
- **Artifact promotion:** the same numbered artifact and checksum are used across environments

## Build

Run from `terraform/build`:

```bash
cd terraform/build
terraform init -backend=false
terraform apply -auto-approve
```

The build:

1. Clones the application repository.
2. Installs npm dependencies.
3. Runs type checks and unit tests.
4. Builds the React application.
5. Creates a numeric build artifact and SHA-256 checksum.

Artifacts are written to `dist/`:

```text
dist/interview-react-app-<build-number>.zip
dist/interview-react-app-<build-number>.zip.sha256
dist/build.json
dist/latest-build.txt
dist/build-counter.txt
```

## Deploy

Run from `terraform/deploy`:

```bash
cd terraform/deploy
terraform init -backend=false

terraform apply -auto-approve -var-file=environments/dev.tfvars
terraform apply -auto-approve -var-file=environments/qa.tfvars
terraform apply -auto-approve -var-file=environments/stg.tfvars
terraform apply -auto-approve -var-file=environments/prd.tfvars
```

Only DEV selects from the latest external build file:

```text
dist/latest-build.txt
```

QA, STG, and PRD derive the build number from the previous environment deployment manifest. A promoted build cannot be changed or skipped.

## Local deployment

Each deployment copies the artifact into:

```text
dist/deployments/dev/
dist/deployments/qa/
dist/deployments/stg/
dist/deployments/prd/
```

Deployment also starts a local HTTP server automatically:

- DEV: <http://127.0.0.1:3001>
- QA: <http://127.0.0.1:3002>
- STG: <http://127.0.0.1:3003>
- PRD: <http://127.0.0.1:3004>

No Azure resources or credentials are required for this demonstration.

## Promotion rules

```text
DEV → QA → STG → PRD
```

- DEV starts with the latest build from `dist/latest-build.txt`.
- QA requires a successful DEV deployment of the same build.
- STG requires a successful QA deployment of the same build.
- PRD requires a successful STG deployment of the same build.
- Artifact checksum, build number, and metadata are validated before deployment.

## Repository structure

```text
.github/workflows/             GitHub build, deployment, and PR pipelines
terraform/build/               Environment-independent Terraform build root
terraform/deploy/              Environment-dependent Terraform deploy root
terraform/environments/        Shared environment tfvars
terraform/modules/local_demo/  Local deployment module
terraform/modules/azure/       Disabled Azure future-state module
scripts/build.sh               Build, test, and package script
scripts/deploy.sh              Verification and local promotion script
scripts/serve.sh               Local environment server
DEMO_PRESENTATION.txt          15-minute demo script
```

## GitHub workflows

- `build.yml`: builds once and publishes a numbered artifact.
- `deploy.yml`: deploys a build to DEV or promotes the existing build through environments.
- `pr-validation.yml`: runs pull request validation through the reusable CI workflow.
- `ci.yml`: reusable application, security, static analysis, and Terraform checks.

Pull requests validate application tests, application build, npm audit, CodeQL, Terraform formatting, initialization, and environment plans.

## Local validation

```bash
terraform fmt -check -recursive
cd terraform/build && terraform init -backend=false && terraform validate
cd ../deploy && terraform init -backend=false && terraform validate
```

## Azure future implementation

The Azure module is present but disabled. Real Azure deployment can be enabled later with Azure Static Web Apps or Storage static websites, GitHub OIDC authentication, environment-specific resource groups, and Azure state storage. This implementation deliberately does not create Azure resources or require Azure credentials.
