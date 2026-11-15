# Week 12: Generate count matrices

This workflow quantifies six HBR/UHR samples with Salmon, combines transcript counts, and sums them by gene. It reuses the chromosome 22 reads, transcript FASTA, and matching GTF from [Week 11](../week11/README.md).

## Run the analysis

From `week12/`, with [Pixi](https://pixi.sh) installed:

```bash
# Link the local Week 11 data without modifying it.
pixi run make prepare
# Index the transcript reference, quantify all samples, and build both matrices.
pixi run make all
# Independently check counts and summarize previously inspected genes.
pixi run make verify
```

If the local Week 11 data are unavailable, use `pixi run make data` instead of `make prepare` to download the tutorial archive. The included `pixi.toml` and `pixi.lock` record the macOS ARM64 environment. GNU make is included; use it through Pixi rather than the older system make.

After quantification, the scripts can also run directly with R from the project root:

```bash
Rscript src/combine_transcript_counts.r
Rscript src/transcripts_as_genes.r
Rscript src/check_counts.r
```

The scripts use base R without extra packages. Inputs, outputs, and tunable parameters are commented at the top. Sample names and ordering come from `design.csv`.

## Methods and results

`combine_transcript_counts.r` reads Salmon's `NumReads` estimated counts, not TPM. It matches transcript IDs exactly to the GTF, including version suffixes, and adds stable gene IDs and common gene names. `transcripts_as_genes.r` sums those counts by stable gene ID, preserving fractional values. Symbols are annotations rather than aggregation keys because different gene IDs can share a name. Missing or ambiguous annotations and inconsistent transcript sets cause an error rather than silent data loss.

- [Transcript matrix](results/transcript_counts.csv): **4,506 transcripts**, with `transcript`, `gene`, `name`, and six sample columns.
- [Gene matrix](results/transcripts_as_genes.csv): **1,371 genes**, with `gene`, `name`, and six sample columns.
- [Selected genes and group means](results/previous_observations.csv).
- [Execution log](results/run.log) and [verification log](results/verification.log).

All transcript/sample values were checked against original Salmon files, and every gene sum was independently recalculated with `tapply`. All checks passed. Aggregation also preserves each sample's total count.

Quantification used Salmon 2.11.0, R 4.6.2, four threads, automatic single-end library detection, and assumed fragment mean/SD of 250/25 bases. All libraries were inferred as SR. The index retained duplicate transcript sequences to preserve annotated transcript IDs. This tutorial uses a transcript-only chromosome 22 reference, without genomic decoys. Mapping rates were 29.4–34.7%, with a low-mapping warning for UHR_2. These are tutorial estimates, not whole-genome expression measurements; the single-end fragment assumptions can also affect results. [Salmon documentation](https://salmon.readthedocs.io/en/latest/salmon.html) explains single-end quantification and recommends decoy-aware references for broader analyses.

## Coverage visualization and previous observations

[Week 11's observations and IGV screenshots](../week11/README.md) provide the earlier visual evidence for these same samples. To reload the reference, GTF, and all six coverage tracks, start IGV, enable command port 60151, and run:

```bash
pixi run make igv
```

This requires the existing `bw/<sample>.bw` tracks. If unavailable, generate coverage using `make batch` in an environment with HISAT2, samtools, deepTools, and GNU parallel installed. Those genome-alignment tools are separate from the included Salmon environment. A fresh IGV inspection was not completed in this session because computer-use permissions were unavailable.

| Gene | HBR mean count | UHR mean count | Comparison with Week 11 |
| --- | ---: | ---: | --- |
| RPL3 | 708.332 | 3145.999 | Strong expression in every sample supports the visual observation. |
| PRAME | 0 | 622.334 | Counts in all UHR samples and zero in HBR support higher expression in UHR. |
| LINC01422 (ENSG00000223704.1) | 3.333 | 4.334 | Low nonzero counts qualify the earlier observation of no visible expression. |
| LINC01422 (ENSG00000235271.5) | 0.333 | 0 | A second gene ID has the same name; mostly zero, with one HBR count. |
| RBX1 | 54.333 | 93.000 | Expressed in both groups; gene totals alone do not identify expressed isoforms. |

These are raw estimated counts, not library-size-normalized expression or a differential-expression test. PRAME's raw UHR/HBR ratio is undefined because the HBR mean is zero. No visible coverage does not prove zero expression, particularly at low counts or when quantification methods differ.

## Experience with AI programming

The work proceeded incrementally: inspect the Makefile and design, combine transcript counts, add annotations, aggregate genes, then verify. Providing the local GTF avoided an unnecessary remote gene-name lookup. Explicitly requesting counts mattered because Salmon also reports TPM.

The initial shell environment had R but no Salmon on its PATH, so a project-local Pixi environment was created. A second challenge was distinguishing symbols from stable gene identifiers: LINC01422 has two IDs and should not be merged by name. The independent check initially encountered an R object-shape mismatch because `tapply` returns an array; converting the comparison to a numeric vector resolved it. Final checks matched all original counts and gene sums.

IGV permissions prevented a fresh visual inspection, so the comparison uses the recorded Week 11 observations. The low mapping rate and limitations are documented alongside the results.
