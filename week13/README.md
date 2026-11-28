# Evaluate Simulations of Differential Expression Methods
This project uses a code adapted from the Biostar Handbook by Dr. Albert Istvan to run a simulation then perform a differential expression analysis on the simulated data.

## Simulating count 

```
# Create the src directory if it doesn't exist.
mkdir -p src

# Download the simulate_counts code.
curl -fsSL https://data.biostarhandbook.com/rscript/simulate_counts.2026.r > \
                                                             src/simulate_counts.r
# Show the parameters that may be used
Rscript src/simulate_counts.r -h
```

**Results**
```
Rscript src/simulate_counts.r

# RNA-Seq count matrix simulation
#
# https://bioconductor.org/packages/release/bioc/html/PROPER.html
# Pass the -h flag to get help on parameters
# Random seed: 27 
# Dispersion: low (bottomly)
# Minimum total count: 10 
# Library size: 1 million reads
# Replicates: 3 
# Total genes: 10000 
# Genes with data: 3434
# Genes that changed: 187 (1.9%)
# Changed genes that pass filter: 152 (81.3%)
# Saving design to: simulated_design.csv 
# Saving counts to: simulated_counts.csv
```

## Differential expression with edgeR

```
$ Rscript src/edger.r  -d simulated_design.csv -c simulated_counts.csv -o edger.csv
#
# Differential expression with edgeR
#
# https://bioconductor.org/packages/release/bioc/html/edgeR.html
# Pass the -h flag to get help on parameters
# Loading design from: simulated_design.csv 
# Reference group: A 
# Comparison group: B 
# Group A has 3 samples
# Group B has 3 samples
# Loading counts from: simulated_counts.csv 
# Input: 10000 genes
# Filtering low-count genes
# Removed: 7776 genes
# Method: qlf 
# Fitting edgeR on 2224 genes
# Contrast: B vs A 
# Fitted: 2224 genes
# Uncorrected P-values < 0.05: 210 (9.4%)
# Significant FDR < 0.05: 83 (3.7%)
# Saving results to: edger.csv 
```

## Differential expression with DESeq2

```
$ Rscript src/deseq2.r  -d simulated_design.csv -c simulated_counts.csv -o deseq2.csv
#
# Differential expression with DESeq2
#
# https://bioconductor.org/packages/release/bioc/html/DESeq2.html
# Pass the -h flag to get help on parameters
# Loading design from: simulated_design.csv 
# Reference group: A 
# Comparison group: B 
# Group A has 3 samples
# Group B has 3 samples
# Loading counts from: simulated_counts.csv 
# Input: 10000 genes
# Filtering genes with total count below: 10 
# Removed: 7175 genes
# Fitting DESeq2 on 2825 genes
# Contrast: B vs A 
# Fitted: 2825 genes
# Uncorrected P-values < 0.05: 207 (7.3%)
# Significant FDR < 0.05: 102 (3.6%)
# Saving results to: deseq2.csv 
```

## Comparision of the known simulation ground truth with the differential expression results 

```
$ Rscript src/evaluate.r simulated_counts.csv edger.csv deseq2.csv 
# Ground truth: simulated_counts.csv 
# Changed genes: 187 of 10000 
# Significance cutoff: FDR < 0.05 

            edger.csv deseq2.csv
TP             77.000     87.000
FP              6.000     15.000
TN           9807.000   9798.000
FN            110.000    100.000
Sensitivity     0.412      0.465
Precision       0.928      0.853
FDR_actual      0.072      0.147

# Overlap of significant genes
# Both methods:           82 ( 76 truly changed )
# Only edger.csv : 1 
# Only deseq2.csv : 20
```

**Do ```edgeR``` and ```DESeq2``` produce the same results?**
No, ```edgeR``` and ```DESeq2``` produce different results. 

**Which method seems to be more accurate?**
DESeq2 produce ```10``` more true positive than edgeR. However, edgeR also produce ```9``` more false positive. edgeR has more precision than DESeq2. 

**If you rerun the simulation, do you get the same results?** No.
