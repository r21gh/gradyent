# Convenience targets. Per-stack ops still use the binary directly (see terraform/README.md).
.PHONY: fmt validate-modules test docs help

# Use whichever binary is installed: prefer terraform, fall back to tofu (OpenTofu).
# Override explicitly with:  make fmt TF=tofu
TF ?= $(shell command -v terraform 2>/dev/null || command -v tofu 2>/dev/null)

ifeq ($(TF),)
$(error Neither 'terraform' nor 'tofu' found on PATH. Install one, or pass TF=/path/to/binary)
endif

help:
	@echo "Using: $(TF)"
	@echo "make fmt              - $(notdir $(TF)) fmt -recursive"
	@echo "make validate-modules - validate each leaf module (no backend/init of envs)"
	@echo "make test             - run native tests for every module with a tests/ dir"
	@echo "make docs             - regenerate each module README with terraform-docs"

fmt:
	$(TF) fmt -recursive terraform/

# Validate modules in isolation (envs need remote state/credentials to init).
validate-modules:
	@for d in terraform/modules/*/; do \
		echo "== validate $$d =="; \
		$(TF) -chdir=$$d init -backend=false >/dev/null && $(TF) -chdir=$$d validate || exit 1; \
	done

# Native module tests (mock providers, no credentials needed).
test:
	@for d in $$(find terraform/modules -type d -name tests | xargs -n1 dirname); do \
		echo "== test $$d =="; \
		$(TF) -chdir=$$d init -backend=false >/dev/null && $(TF) -chdir=$$d test || exit 1; \
	done

# Regenerate the terraform-docs section of each module README (needs terraform-docs on PATH).
docs:
	@for d in terraform/modules/*/; do terraform-docs --config .terraform-docs.yml $$d; done
