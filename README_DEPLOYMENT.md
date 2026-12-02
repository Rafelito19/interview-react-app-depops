# Interview React App Demo

## Build

Builds are global and do not require an environment:

```bash
cd terraform/build
terraform init -backend=false
terraform apply -auto-approve
```

The build number increments automatically.

## Deploy

Deployments require an environment tfvars file and an existing build number:

```bash
cd terraform/deploy
terraform init -backend=false

terraform apply -auto-approve -var-file=environments/dev.tfvars -var='build_number=3'
terraform apply -auto-approve -var-file=environments/qa.tfvars
terraform apply -auto-approve -var-file=environments/stg.tfvars
terraform apply -auto-approve -var-file=environments/prd.tfvars
```

Promotion order:

```text
DEV → QA → STG → PRD
```

## Environment availability

Deployment starts the app immediately:

- DEV: <http://127.0.0.1:3001>
- QA: <http://127.0.0.1:3002>
- STG: <http://127.0.0.1:3003>
- PRD: <http://127.0.0.1:3004>

There is no separate serve command.

## Artifacts

```text
dist/interview-react-app-<build-number>.zip
dist/interview-react-app-<build-number>.zip.sha256
dist/build.json
dist/latest-build.txt
```

## Azure

The local deployment is implemented. Azure resources are disabled and require no credentials.
