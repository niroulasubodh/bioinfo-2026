# Week 14: PCA and heatmaps of MRSA RNA-seq data

This workflow downloads a design file and raw gene-count matrix, performs differential expression analysis with DESeq2, and generates a PCA plot and heatmaps. The design contains six samples: three NT replicates (NT1–NT3) and three NaP replicates (NaP1–NaP3).

## Reproduce the results

```bash
make install
make all
```

The Makefile downloads missing inputs into `csv/`. DESeq2 runs when its saved analysis is missing or its inputs or script have changed; the plotting step runs each time. Individual stages are available as `make download`, `make deseq`, and `make plots`.

To delete downloaded inputs and generated outputs and rebuild everything:

```bash
make clean
make all
```
Changing a download URL alone does not replace an existing CSV; clean the generated files first when switching datasets.


## What the plots show

### PCA

![](plots/pca.png)

PC1 explains 94.2% of the variance and clearly separates all three NT samples from all three NaP samples. PC2 explains 3.5%. NT1 and NT2 are close together, while NT3 is separated from them along PC2. The NaP replicates also vary along PC2 but remain together on PC1. Thus, the dominant expression difference follows the experimental groups, with smaller differences among replicates.

### Gene-expression heatmap

![View top-variable-gene heatmap](plots/top_variable_genes_heatmap.png)

The 50 most variable genes show clear blocks of relatively higher expression in one group and lower expression in the other, with broadly consistent patterns among replicates. The column clustering separates NT from NaP. Heatmap colors represent expression relative to each gene's own mean, so they should not be used to compare absolute abundance between different genes.

### Does this look successful and robust?

The experiment appears successful at detecting a reproducible difference between NT and NaP: the groups separate strongly in PCA, cluster separately in heatmaps, and show many statistically significant expression changes. Replicates are broadly consistent, although NT3 deserves closer inspection because of its PC2 position. It is not sufficient to label NT3 a failed sample from these plots alone.

