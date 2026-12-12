# Functional enrichment of human airway RNA-seq data

This project compares dexamethasone-treated (Dex) human airway cells with untreated controls (Ctrl), identifies differentially expressed genes with DESeq2, and tests for overrepresented Gene Ontology Biological Process (GO BP) terms. A Makefile automates data download, analysis, and plotting.

## Methods

### Differential expression

The script [src/differential_expression.R](src/differential_expression.R) validates sample names and integer counts, then retains genes with at least 10 counts in at least four samples. DESeq2 normalizes counts and fits the paired design `~ celltype + group`, accounting for differences between cell types when comparing Dex with Ctrl.

The contrast is **Dex versus Ctrl**: positive log2 fold changes indicate higher expression in Dex. Genes are selected using both:

- Benjamini–Hochberg (BH) adjusted p-value **< 0.05**.
- Absolute log2 fold change **≥ 1**, corresponding to at least a twofold change.

The fold-change threshold is applied after DESeq2 testing. Genes without an adjusted p-value are excluded from the DE list and enrichment background. The DESeq2 summary reports significance based on adjusted p-values alone. 

### Functional enrichment

The script [src/enrichment.R](src/enrichment.R) removes Ensembl version suffixes and maps genes to Entrez IDs using `org.Hs.eg.db`. Unmapped genes are excluded and mapped Entrez IDs are deduplicated.

`clusterProfiler::enrichGO` performs GO BP overrepresentation tests separately for all DE genes, upregulated DE genes, and downregulated DE genes. The supplied background consists of mapped genes with a nonmissing DESeq2 adjusted p-value, rather than the entire human genome. GO testing uses the annotated portion of this background and considers gene sets containing 10–500 background genes. BH correction is applied separately within each of the three analyses; terms with adjusted p-value < 0.05 are considered significant.

### Enrichment Plot

[View GO BP Enrichment Plot](plots/go_bp_all.pdf)

## Reproduce the analysis

Run commands from this project directory. Requirements are R with `Rscript`, Make, `curl`, and internet access for package installation and data download. The installer adds missing packages: DESeq2, clusterProfiler, org.Hs.eg.db, and ggplot2, using BiocManager where needed.

```bash
# Install missing R packages once.
make install

# Download data, run DE and enrichment analyses, and generate all plots.
make all
```

`make` is equivalent to `make all`. Plots are written to the top-level `plots/` directory, and tables and saved R objects go to `results/`. Analysis targets rerun on each invocation; downloaded CSVs are reused when present. `make all` checks that all five figures exist in both PNG and PDF formats before reporting completion.

Thresholds can be changed on the command line:

```bash
make all FDR=0.01 LFC=1
```

`FDR` controls both the DE adjusted-p-value cutoff and the enrichment significance cutoff. `LFC` controls the minimum absolute log2 fold change for the DE gene list. Defaults are `FDR=0.05` and `LFC=1`.

Other targets are:

| Command | Action |
| --- | --- |
| `make download` | Download missing input CSVs. |
| `make de` | Download inputs if needed and run differential expression. |
| `make enrichment` | Run DE, then GO BP enrichment. |
| `make plots` | Run the workflow and generate all figures. |
| `make clean` | Delete `data/`, `results/`, and `plots/`; retain source code. |

To regenerate only figures from existing `results/de.rds` and `results/enrichment.rds`, without rerunning the analyses:

```bash
Rscript src/plots.R results
```

For a complete fresh run, use `make clean` followed by `make all`. Package and annotation versions can affect results; the workflow saves R session information in `results/de_session_info.txt` and `results/enrichment_session_info.txt`. Package versions are recorded, but are not pinned by the installer.


## Output files

| Location | Contents |
| --- | --- |
| `results/differential_expression.csv` | DESeq2 results for count-filtered genes, with identifiers and a DE selection flag. |
| `results/de_genes.csv` | Genes passing both DE thresholds. |
| `results/normalized_counts.csv` | DESeq2 normalized counts. |
| `results/gene_id_mapping.csv` | Ensembl-to-Entrez mapping used for enrichment. |
| `results/mapping_summary.csv` | Input and mapped gene counts for each enrichment set. |
| `results/go_bp_{all,up,down}.csv` | Returned enrichment results before the reporting FDR cutoff. |
| `results/go_bp_{all,up,down}_significant.csv` | Enrichment results passing the FDR cutoff. |
| `results/go_bp_{all,up,down}_plotted.csv` | The selected rows displayed in each GO BP plot. |
| `results/de.rds`, `results/enrichment.rds` | Saved analysis objects used for plotting. |
| `results/de_summary.txt`, `results/*session_info.txt` | DESeq2 summary and software versions. |
| `plots/` | `pca`, `volcano`, `go_bp_all`, `go_bp_up`, and `go_bp_down`, each as PNG and PDF. |
