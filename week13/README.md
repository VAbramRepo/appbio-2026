# Assignment 13: Evaluating RNA Seq Differential Expression

## Initial Output

Upon running , my initial output was: 

```

#
# https://bioconductor.org/packages/release/bioc/html/PROPER.html
# Pass the -h flag to get help on parameters
# Random seed: 46
# Dispersion: low (bottomly)
# Minimum total count: 10
# Library size: 1 million reads
# Replicates: 3
# Total genes: 10000
# Genes with data: 3506
# Genes that changed: 172 (1.7%)
# Changed genes that pass filter: 138 (80.2%)
# Saving design to: simulated_design.csv
# Saving counts to: simulated_counts.csv
```

So, 172 genes have actually changed. 138 of these should be able to be read reliably. 

If we run edger using 

```
# Download the edger code.
curl -fsSL https://data.biostarhandbook.com/rscript/edger.2026.r > src/edger.r

# Run the differential expression.
Rscript src/edger.r -c simulated_counts.csv -d simulated_design.csv
```

We get an output of it: 

```
# Pass the -h flag to get help on parameters
# Loading design from: simulated_design.csv
# Reference group: A
# Comparison group: B
# Group A has 3 samples
# Group B has 3 samples
# Loading counts from: simulated_counts.csv
# Input: 10000 genes
# Filtering low-count genes
# Removed: 7705 genes
# Method: qlf
# Fitting edgeR on 2295 genes
# Contrast: B vs A
# Fitted: 2295 genes
# Uncorrected P-values < 0.05: 200 (8.7%)
# Significant FDR < 0.05: 66 (2.9%)
# Saving results to: edger.csv
```

Thus, we detected only 66 out of 138 easily detectable genes. 


