# Generate a Count Matrix
This project uses a Makefile adapted from the Biostar Handbook by Dr. Albert Istvan to quantify transcript expression with Salmon. R scripts combine transcript counts across all samples into a single matrix and sum them by gene name to generate a gene-level count matrix.

# Setting up Environment

Run these commands from the `week12` directory:

```bash
# Create the Pixi project from environment.yml
pixi init --import environment.yml

# Install the required tools
pixi install

# Activate the environment
pixi shell
```

# Reproduce Results

After activating the environment, run the following commands from `week12`:

```bash
# Download the tutorial reads and reference files if needed
make data

# Build the Salmon index and quantify every sample in design.csv
make batch

# Combine transcript counts across samples
Rscript src/combine_transcript_counts.r

# Sum transcript counts by common gene name
Rscript src/combine_gene_from_transcript.r
```

The scripts save the following outputs:

- `results/transcript_counts.csv`: transcript counts with one column per sample, ordered by `design.csv`.
- `results/gene_counts.tsv`: counts summed across transcripts sharing a common gene name, with the original sample names preserved.
- `results/unmapped_transcripts.tsv`: transcripts without an unambiguous gene-name mapping, excluded from the gene matrix.


# Results

**Count matrices have gene names associated with each row.**
```
# Visualize top gene counts
cat results/gene_counts.tsv | head
transcript_id   gene    HBR_1   HBR_2   HBR_3   UHR_1   UHR_2   UHR_3
ENST00000615943.1       U2      0       0       0       0       0       0
ENST00000618365.1       CU459211.1      0       0       0       0       0       0
ENST00000623473.1       CU104787.1      0       0       0       0       0       0
ENST00000624155.1       BAGE5   0       0       0       0       0       0
ENST00000422332.1       ACTR3BP6        0       0       0       0       0       0
ENST00000612732.1       5_8S_rRNA       0       0       0       0       0       0
ENST00000614148.1       AC137488.1      0       0       0       0       0       0
ENST00000614087.1       AC137488.2      0       0       0       0       0       0
ENST00000621672.1       CU013544.1      0       0       0       0       0       0
```
**The RPL gene counts are consistent with the results visualized in Week 11: RPL3 is highly expressed in all samples, with relatively higher expression in UHR.**

```
# Look RPL gene
$ awk -F '\t' 'NR == 1 || $2 == "RPL3"' results/gene_counts.tsv | cut -f2-
gene    HBR_1   HBR_2   HBR_3   UHR_1   UHR_2   UHR_3
RPL3    653.999 753.999 717.001 4008.999        2393    3036
```

# Thoughts/Experience about AI Use

I think AI is really useful for getting help with coding, especially when I need to understand a task or get started on a script. However, I’ve learned that writing an appropriate prompt is essential to getting a useful answer. The more context I provide—such as the input file names, file formats, and expected output—the more relevant the code is.

This process showed me that AI-generated code still needs to be reviewed and tested against the actual data. Clear prompts helped me get closer to the desired solution, while checking the output helped me catch assumptions or mismatches before relying on the results.
