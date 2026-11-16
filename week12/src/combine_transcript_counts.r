# Combine Salmon estimated transcript counts into a matrix ordered by design.csv.

# Sample design defining sample names and output column order.
DESIGN_FILE = "design.csv"

# Directory containing <sample>/quant.sf files from Salmon.
COUNT_DIR = "counts"

# Output CSV with a transcript identifier and one count column per sample.
OUTPUT_FILE = "results/transcript_counts.csv"

message("# Checking the tximport package")
if (!requireNamespace("tximport", quietly = TRUE)) {
    stop("The tximport package is required. Run this script in your R environment with tximport installed.")
}

message("# Loading sample design from: ", DESIGN_FILE)
design <- read.csv(DESIGN_FILE, stringsAsFactors = FALSE, check.names = FALSE)
if (!"sample" %in% names(design) || nrow(design) == 0) {
    stop("The design must contain a sample column and at least one sample.")
}
samples <- design$sample
if (anyNA(samples) || any(!nzchar(samples)) || anyDuplicated(samples)) {
    stop("Sample names must be nonempty and unique.")
}
if ("transcript" %in% samples) {
    stop("The sample name 'transcript' is reserved for the identifier column.")
}

files <- file.path(COUNT_DIR, samples, "quant.sf")
names(files) <- samples
if (any(!file.exists(files))) {
    stop("Missing Salmon files: ", paste(files[!file.exists(files)], collapse = ", "))
}

message("# Importing Salmon estimated transcript counts for ", length(samples), " samples")
txi <- tximport::tximport(
    files,
    type = "salmon",
    txOut = TRUE,
    dropInfReps = TRUE,
    countsFromAbundance = "no",
    importer = function(path) read.delim(path, check.names = FALSE)
)
counts <- txi$counts[, samples, drop = FALSE]
if (any(!is.finite(counts)) || any(counts < 0)) {
    stop("Imported counts must be finite and nonnegative.")
}

output <- data.frame(transcript = rownames(counts), counts, check.names = FALSE)
message("# Saving transcript count matrix to: ", OUTPUT_FILE)
dir.create(dirname(OUTPUT_FILE), recursive = TRUE, showWarnings = FALSE)
write.csv(output, OUTPUT_FILE, row.names = FALSE)
message("# Completed: ", nrow(counts), " transcripts and ", ncol(counts), " samples")
