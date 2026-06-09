# Convenience targets. Per-stack ops still use terraform directly (see terraform/README.md).
.PHONY: fmt validate-modules lint help

help:
	@echo "make fmt              - terraform fmt -recursive"
	@echo "make validate-modules - terraform validate each leaf module (no backend/init of envs)"

fmt:
	terraform fmt -recursive terraform/

# Validate modules in isolation (envs need remote state/credentials to init).
validate-modules:
	@for d in terraform/modules/*/; do \
		echo "== validate $$d =="; \
		terraform -chdir=$$d init -backend=false >/dev/null && terraform -chdir=$$d validate || exit 1; \
	done
