# -----------------------------------------------------------------------------
# Radar range-Doppler accelerator  -  top-level Makefile
#
# Open-source flows (lint, sim, formal, model) run locally and in CI.
# Vivado flows (synth, bit, program, dse) need AMD Vivado on PATH.
# -----------------------------------------------------------------------------

SHELL     := /bin/bash
PYTHON    ?= python3
VIVADO    ?= vivado
TOP       ?= basys3_top
BUILD     ?= build

RTL_FILES := $(shell grep -vE '^\s*(//|\#|$$)' rtl/filelist.f)
SBY_FILES := $(wildcard formal/*/*.sby)

.DEFAULT_GOAL := help

.PHONY: help
help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | \
	  awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

# ---- Lint -------------------------------------------------------------------
.PHONY: lint lint-verible lint-verilator format
lint: lint-verible lint-verilator ## Run all linters

lint-verible: ## Style lint with Verible
	verible-verilog-lint --rules_config .rules.verible_lint $(RTL_FILES)

lint-verilator: ## Semantic lint with Verilator (-Wall)
	verilator --lint-only -Wall -f rtl/filelist.f --top-module $(TOP)

format: ## Format RTL in place with verible-verilog-format
	verible-verilog-format --inplace --flagfile .verible_format $(RTL_FILES)

# ---- Verification -----------------------------------------------------------
.PHONY: model sim formal test
model: ## Golden-model unit tests (pytest)
	$(PYTHON) -m pytest -q model

sim: ## Block-level cocotb testbenches on Verilator (WAVES=1 for traces)
	$(PYTHON) -m pytest -q tb

formal: ## SymbiYosys proofs for every formal/*/*.sby
	@set -e; for f in $(SBY_FILES); do \
	  echo "== $$f"; (cd $$(dirname $$f) && sby -f $$(basename $$f)); \
	done

test: lint model sim formal ## Everything CI runs

# ---- Implementation (Vivado) -------------------------------------------------
.PHONY: synth bit program dse
synth: ## Vivado synthesis only, reports in build/vivado/reports
	@mkdir -p $(BUILD)
	$(VIVADO) -mode batch -nojournal -log $(BUILD)/vivado_synth.log \
	  -source syn/tcl/build.tcl -tclargs -top $(TOP) -synth_only

bit: ## Full Vivado build: bitstream + timing/util/power/CDC reports
	@mkdir -p $(BUILD)
	$(VIVADO) -mode batch -nojournal -log $(BUILD)/vivado.log \
	  -source syn/tcl/build.tcl -tclargs -top $(TOP)

program: ## Program the Basys 3 over USB-JTAG
	$(VIVADO) -mode batch -nojournal -source syn/tcl/program.tcl \
	  -tclargs $(BUILD)/vivado/$(TOP).bit

dse: ## Design-space exploration sweep (planned, see docs/spec)
	@echo "DSE sweep not implemented yet: it lands with the FFT core (milestone M3)."

# ---- Housekeeping -----------------------------------------------------------
.PHONY: clean
clean: ## Remove all generated files
	rm -rf $(BUILD) .pytest_cache
	rm -rf formal/*/*_prove formal/*/*_cover
	find . -name __pycache__ -type d -prune -exec rm -rf {} +
