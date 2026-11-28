#
# Evaluate differential expression results against the simulated ground truth.
#
# Usage:
#   Rscript src/evaluate.r simulated_counts.csv edger.csv 
#
# The first file holds the truth (gene + status columns).
# Every file after it is a DE result with an FDR column.
#

args <- commandArgs(trailingOnly = TRUE)

if (length(args) < 2) {
  stop("Usage: Rscript evaluate.r simulated_counts.csv result1.csv [result2.csv ...]")
}

# FDR cutoff for calling a gene significant.
cutoff <- 0.05

# Read the ground truth: the first column is the gene name.
truth <- read.csv(args[1], stringsAsFactors = FALSE)
truth <- data.frame(id = truth[[1]], status = truth$status)

# Score one result file. Returns the counts and the significant gene names.
evaluate <- function(fname) {
  res <- read.csv(fname, stringsAsFactors = FALSE)
  res <- data.frame(id = res[[1]], FDR = res$FDR)

  # Join against ALL simulated genes. Genes the method filtered out (missing)
  # or could not test (NA) count as not significant.
  data <- merge(truth, res, by = "id", all.x = TRUE)
  data$FDR[is.na(data$FDR)] <- 1

  changed <- data$status == "changed"
  signif  <- data$FDR < cutoff

  tp <- sum(changed & signif)
  fp <- sum(!changed & signif)
  tn <- sum(!changed & !signif)
  fn <- sum(changed & !signif)

  list(
    counts = c(
      TP = tp, FP = fp, TN = tn, FN = fn,
      Sensitivity = round(tp / (tp + fn), 3),           # fraction of true changes found
      Precision   = round(tp / max(tp + fp, 1), 3),     # fraction of calls that are real
      FDR_actual  = round(fp / max(tp + fp, 1), 3)      # observed false discovery rate
    ),
    signif = data$id[signif]
  )
}

cat("# Ground truth:", args[1], "\n")
cat("# Changed genes:", sum(truth$status == "changed"), "of", nrow(truth), "\n")
cat("# Significance cutoff: FDR <", cutoff, "\n\n")

results <- lapply(args[-1], evaluate)
names(results) <- basename(args[-1])

# Side-by-side table of all methods.
table <- sapply(results, function(x) x$counts)
print(table)

# If two methods were given, compare which genes they call significant.
if (length(results) == 2) {
  a <- results[[1]]$signif
  b <- results[[2]]$signif
  changed <- truth$id[truth$status == "changed"]
  both <- intersect(a, b)

  cat("\n# Overlap of significant genes\n")
  cat("# Both methods:          ", length(both),
      "(", sum(both %in% changed), "truly changed )\n")
  cat("# Only", names(results)[1], ":", length(setdiff(a, b)), "\n")
  cat("# Only", names(results)[2], ":", length(setdiff(b, a)), "\n")
}