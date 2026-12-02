.PHONY: build test serve dev qa stg prd fmt check terraform-plan deploy-promote

BUILD_NUMBER ?=

build:
	@if [ -n "$(BUILD_NUMBER)" ]; then VERSION=$(BUILD_NUMBER) scripts/build.sh; else scripts/build.sh; fi

test:
	@tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; git clone --depth 1 https://github.com/InvestorFlow-Public/interview-react-app.git "$$tmp/app"; cd "$$tmp/app/my-app" && npm ci && npm run typecheck && CI=true npm test -- --watchAll=false

serve:
	DIST_DIR=$(PWD)/dist ENVIRONMENT=$(ENVIRONMENT) PORT=$(PORT) scripts/serve.sh

fmt:
	terraform fmt -recursive

check:
	terraform fmt -check -recursive
	cd my-app && npm run typecheck

terraform-plan:
	@test -n "$(ENVIRONMENT)" || (echo "ENVIRONMENT is required (dev, qa, stg, prd)"; exit 2)
	@cd terraform && terraform init -backend=false && terraform plan -var-file="environments/$(ENVIRONMENT).tfvars" -var="build_number=$(BUILD_NUMBER)" -var="artifact_path=$(PWD)/dist/interview-react-app-$(BUILD_NUMBER).zip"

deploy-promote:
	@test -n "$(ENVIRONMENT)" || (echo "ENVIRONMENT is required (dev, qa, stg, prd)"; exit 2)
	ENVIRONMENT=$(ENVIRONMENT) ARTIFACT=$(PWD)/dist/interview-react-app-$(BUILD_NUMBER).zip scripts/deploy.sh

terraform-dev:	$(MAKE) terraform-plan ENVIRONMENT=dev BUILD_NUMBER=$(BUILD_NUMBER)
terraform-qa:	$(MAKE) terraform-plan ENVIRONMENT=qa BUILD_NUMBER=$(BUILD_NUMBER)
terraform-stg:	$(MAKE) terraform-plan ENVIRONMENT=stg BUILD_NUMBER=$(BUILD_NUMBER)
terraform-prd:	$(MAKE) terraform-plan ENVIRONMENT=prd BUILD_NUMBER=$(BUILD_NUMBER)
