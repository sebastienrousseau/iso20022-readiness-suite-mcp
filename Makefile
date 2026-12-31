.PHONY: help install dev test lint format type-check security pip-compile clean examples demo check man man-check install-man uninstall-man

PYTHON ?= python3
POETRY ?= poetry

help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

install: ## Install production dependencies
	$(POETRY) install --only main

dev: ## Install all dependencies (including dev)
	$(POETRY) install

test: ## Run tests
	$(POETRY) run pytest tests/ -v

lint: ## Run linters (ruff + black check)
	$(POETRY) run ruff check iso20022_readiness_suite_mcp/ tests/
	$(POETRY) run black --check iso20022_readiness_suite_mcp/ tests/

format: ## Auto-format code (ruff fix + black)
	$(POETRY) run ruff check --fix iso20022_readiness_suite_mcp/ tests/
	$(POETRY) run black iso20022_readiness_suite_mcp/ tests/

type-check: ## Run mypy type checking
	$(POETRY) run mypy iso20022_readiness_suite_mcp/

security: ## Run security scan (bandit)
	$(POETRY) run bandit -r iso20022_readiness_suite_mcp/ -c pyproject.toml 2>/dev/null || \
		$(POETRY) run bandit -r iso20022_readiness_suite_mcp/ -ll

pip-compile: ## Regenerate hash-pinned requirements/*.txt from requirements/*.in
	@command -v uv >/dev/null || { echo "uv is required: https://docs.astral.sh/uv/"; exit 1; }
	@for f in requirements/*.in; do \
		echo "compiling $$f"; \
		py=3.10; [ "$$f" = requirements/build.in ] && py=3.12; \
		uv pip compile --quiet --generate-hashes --universal \
			--python-version "$$py" "$$f" -o "$${f%.in}.txt"; \
	done

# The manual page: the options come from the argument parser, the rest from
# man/iso20022-readiness-suite-mcp.include. Nobody edits the page itself.
PROG := iso20022-readiness-suite-mcp
VERSION := $(shell sed -n 's/^version = "\(.*\)"/\1/p' pyproject.toml)
BUILD ?= build
MAN_PYTHON ?= $(POETRY) run python
MANPAGE := $(BUILD)/man/$(PROG).1
PREFIX ?= /usr/local
MANDIR ?= $(PREFIX)/share/man/man1

man: ## Build the manual page from the argument parser
	@mkdir -p $(dir $(MANPAGE))
	COLUMNS=80 $(MAN_PYTHON) -c 'from argparse_manpage.cli import main; main()' \
		--module iso20022_readiness_suite_mcp._command_line --function build_parser \
		--prog $(PROG) --project-name $(PROG) --version $(VERSION) \
		--description "MCP server for ISO 20022 readiness checks" \
		--manual-title "$(PROG) manual" --author "Sebastien Rousseau" \
		--url https://github.com/sebastienrousseau/$(PROG) \
		--include man/$(PROG).include --output $(MANPAGE)

man-check: man ## Fail when man has anything to say about the page
	@out=$$(man --warnings -E UTF-8 -l -Tutf8 -Z $(MANPAGE) 2>&1 >/dev/null) \
		&& test -z "$$out" || { echo "$$out" >&2; exit 1; }

install-man: man ## Install the manual page under DESTDIR/PREFIX
	install -d $(DESTDIR)$(MANDIR)
	install -m 644 $(MANPAGE) $(DESTDIR)$(MANDIR)/$(PROG).1

uninstall-man: ## Remove the manual page from DESTDIR/PREFIX
	rm -f $(DESTDIR)$(MANDIR)/$(PROG).1

clean: ## Remove build artifacts and caches
	rm -rf build/ dist/ *.egg-info .eggs/
	rm -rf .pytest_cache/ .mypy_cache/ .ruff_cache/ htmlcov/
	rm -rf coverage.xml .coverage
	find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name '*.pyc' -delete 2>/dev/null || true

examples: ## Verify example scripts run (examples/*.py)
	@found=0; \
	for ex in examples/*.py; do \
		[ -e "$$ex" ] || continue; \
		found=1; \
		echo "running $$ex"; \
		$(POETRY) run python "$$ex" || exit 1; \
	done; \
	if [ "$$found" = 0 ]; then echo "no example scripts found in examples/"; fi

demo: ## Render the README demo GIF with VHS
	vhs .github/demo.tape

check: lint type-check test man-check ## Run all gates (REQUIRED before commit): lint + type-check + test

