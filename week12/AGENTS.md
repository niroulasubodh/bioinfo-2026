# Coding conventions

Follow these conventions whenever writing code for this project:

- Do one thing at a time and do it well. Keep code consistent, generic, and reusable.
- Put all source code in `src/`.
- Make every program runnable from the project root, using paths relative to that root (for example, `Rscript src/myprogram.r`). R scripts should also run in RStudio with the working directory set to the project root.
- Begin each script with a comment summarizing what the program does.
- List all inputs, outputs, parameters, and options at the top of the script, consistent with the Makefile conventions.
- Write user-tunable parameter names in capital letters and add a comment explaining each parameter.
- Print progress messages for each meaningful step, including loading inputs, computing results, and saving outputs. Announce steps before they run and report completion where useful.
- Prefix console progress messages with `#`, for example `# Loading gene counts from: results/gene_counts.csv`.
- Save plots as PDF by default for zoomable vector graphics.

Example R script configuration:

```r
# Input gene counts
COUNT_FILE = "results/gene_counts.csv"

# Output PCA plot
PCA_PLOT = "results/pca.pdf"

# P-value threshold
PVAL = 0.05
```

## Gene count workflow reference

The user supplied the Biostar Handbook lesson "Build the gene counts" as guidance for future work. Apply this workflow when requested; saving this guidance does not itself request execution of the analysis.

- Inspect the project's `Makefile`, `design.csv`, count files, and reference annotation to establish the actual inputs and environment. Use the same activated environment as the user.
- Combine per-sample featureCounts files from `counts/` with an R script at `src/combine_gene_counts.r`, saving the combined matrix to `results/gene_counts.csv`.
- Use sample names and ordering from `design.csv`. Match counts by gene identifier and verify that sample columns correspond to the intended source files. Exclude featureCounts `.summary` files from the gene count inputs.
- Include a `gene` column for gene identifiers, a `name` column for common gene names, and one count column per sample.
- Prefer extracting gene names from the project's GTF annotation when available. Avoid unnecessary dependencies or remote lookups; consider alternatives such as biomaRt only when needed, with the organism established.
- Use `src/summarize_gene_counts.r` for a separate summary of the count matrix, averaging counts within groups defined in `design.csv`.
- Report genes not expressed (group mean equal to zero), expressed (group mean greater than zero), and expression bins: zero, greater than zero but less than 1, 1 to less than 10, 10 to less than 100, 100 to less than 1000, and 1000 or more.
- Verify results independently: spot-check selected genes against original count files and independently count selected expression bins, using tools such as `xan` when available. Treat lesson example counts and sample names as illustrations, not expected results for every dataset.
- Run scripts from the project root, for example `Rscript src/combine_gene_counts.r` and `Rscript src/summarize_gene_counts.r`.
- Work incrementally, inspect outputs, and verify sample alignment and calculations before downstream analysis.

## Transcript count workflow reference

The user also supplied the Biostar Handbook lesson "Build the transcript counts" as guidance for future work. Apply it when requested; this reference does not itself request running the analysis.

- Inspect `Makefile`, `design.csv`, and Salmon quantifications such as `counts/HBR_1/quant.sf` before implementing the workflow.
- Use `src/combine_transcript_counts.r` to combine Salmon transcript counts into `results/transcript_counts.csv`, with one row per transcript and sample columns named and ordered according to `design.csv`.
- Prefer `tximport` when appropriate. For transcript-level import use `txOut = TRUE`; select `txi$counts` for the requested count matrix, rather than `txi$abundance` (TPM). Do not substitute TPM for counts in count-based statistical analyses.
- Preserve fractional estimated counts from Salmon rather than rounding them unnecessarily.
- Add transcript-to-gene annotations from the matching reference, including common gene names where available. The lesson's transcript output uses `transcript` and `gene` annotation columns, with `gene` displaying the common gene name; distinguish common names from stable gene identifiers when constructing mappings.
- Summarize transcripts to genes by adding counts for transcripts belonging to the same gene, using a validated transcript-to-gene identifier mapping. The lesson's output is `results/transcripts_as_genes.csv`, with `gene` identifiers, `name` annotations, and sample count columns.
- When comparing genome-derived and transcript-derived gene matrices, align gene identifiers and samples first and compute mean expression within each group from `design.csv`.
- Use `src/compare_gene_counts.r` for such comparisons. Define absolute error as `abs(genome_mean - transcript_mean)` and relative error as that absolute error divided by `(genome_mean + transcript_mean) / 2`; define relative error as zero when both means are zero.
- Report the number of compared genes, mean and median absolute and relative errors by group, and genes with the largest discrepancies. Treat the lesson's numerical results as illustrations, not fixed expectations.
- Investigate reference/annotation compatibility and quantification method differences when interpreting discrepancies; do not infer a cause or downstream differential-expression outcome without checking it.
- For reusable workflows, consider saving transcript-to-gene and gene-name mappings for later imports. Choose local annotation or packages such as `tximport` and `biomaRt` according to the available references and task requirements.
