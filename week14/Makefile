# Run the complete workflow with: make
# Install missing R packages with: make install
RSCRIPT ?= Rscript
DESIGN_URL ?= https://data.biostarhandbook.com/data/design.mrsa.2026.csv
COUNTS_URL ?= https://data.biostarhandbook.com/data/gene_counts.mrsa.2026.csv

.DEFAULT_GOAL := all
.DELETE_ON_ERROR:
.PHONY: all download design download_design_file count_matrices deseq plots install clean

all: plots

download: design count_matrices
design: csv/design.csv
download_design_file: csv/design.csv
count_matrices: csv/gene_counts.csv

csv/design.csv:
	mkdir -p csv
	curl -fsSL --retry 3 "$(strip $(DESIGN_URL))" -o $@.tmp
	mv $@.tmp $@

csv/gene_counts.csv:
	mkdir -p csv
	curl -fsSL --retry 3 "$(strip $(COUNTS_URL))" -o $@.tmp
	mv $@.tmp $@

deseq: results/deseq2.rds

results/deseq2.rds: src/deseq.R csv/design.csv csv/gene_counts.csv
	$(RSCRIPT) src/deseq.R csv/gene_counts.csv csv/design.csv results

plots: results/deseq2.rds src/plots.R
	$(RSCRIPT) src/plots.R results/deseq2.rds plots

# Remove only files created by this workflow, preserving scripts and other files.
clean:
	rm -f csv/design.csv csv/gene_counts.csv csv/design.csv.tmp csv/gene_counts.csv.tmp
	rm -f results/deseq2.rds results/deseq2_results.csv results/normalized_counts.csv results/vst_counts.csv results/sessionInfo.txt
	rm -f plots/pca.pdf plots/sample_distance_heatmap.pdf plots/top_variable_genes_heatmap.pdf

install:
	$(RSCRIPT) -e 'if (!requireNamespace("BiocManager", quietly = TRUE)) install.packages("BiocManager", repos = "https://cloud.r-project.org"); BiocManager::install(c("DESeq2", "ggplot2", "pheatmap"), ask = FALSE, update = FALSE)'
