# Install dependencies once with: make install
# Run the complete workflow with: make
# Override thresholds with: make FDR=0.05 LFC=1
# Analysis targets rerun deliberately so changed parameters take effect.
.DEFAULT_GOAL := all
.DELETE_ON_ERROR:

RSCRIPT ?= Rscript
DESIGN_URL ?= https://data.biostarhandbook.com/data/design.airway.2026.csv
COUNTS_URL ?= https://data.biostarhandbook.com/data/gene_counts.airway.2026.csv
FDR ?= 0.05
LFC ?= 1

.PHONY: all install download de enrichment plots
all: plots

install:
	$(RSCRIPT) src/install.R

download: data/design.csv data/count-matrix.csv

data/design.csv:
	mkdir -p data
	curl --fail --location --retry 3 "$(DESIGN_URL)" -o "$@.tmp"
	mv "$@.tmp" "$@"

data/count-matrix.csv:
	mkdir -p data
	curl --fail --location --retry 3 "$(COUNTS_URL)" -o "$@.tmp"
	mv "$@.tmp" "$@"

de: download
	$(RSCRIPT) src/differential_expression.R data/count-matrix.csv data/design.csv results "$(FDR)" "$(LFC)"

enrichment: de
	$(RSCRIPT) src/enrichment.R results

plots: enrichment
	$(RSCRIPT) src/plots.R results
