# Assignment 13: Evaluating RNA Seq Differential Expression

## Generating a Simulation

Use 
```

# Download the simulate_counts code.
curl -fsSL https://data.biostarhandbook.com/rscript/simulate_counts.2026.r > \
                                                             src/simulate_counts.r
# Show the parameters that may be used
Rscript src/simulate_counts.r 
```
To create a simulation. Importantly, do not rerun this code until done analyzing the first simulation--it will write over itself readily. 

Next, use the makefile with 
```
make
```

To download edegR and DEseq2 scripts, use them to analyze the simulated counts, generate lists of True positives, False positives, True negatives, and False Negatives, and finally summarize the data. 


## Initial Simulation Data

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


## edgeR Classification 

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

## Accuracy Comparision 

I used the prompt 

>I have three files. In each, one row equals one gene. The simulated_count file contains a column which says whether a gene has changed or not. The edger.csv file contains a column called FDR. I want code that finds: True positives - genes that were changed and have an FDR < 0.05, False positives - genes that were unchangedyet haveFDR < 0.05, True negatives - genes that were unchangedand haveFDR >= 0.05, False negatives - genes that were changedyet haveFDR >= 0.05`" to determine how many of the 66 genes were *actually* upregulated in the original dataset. 

Because it did not initally do this, I added the prompt 
"I want the script output to include the summary of each classification: TP, FP, TN, FN"


The output was 
```
#TP: 63
# FP: 3
# TN: 2184
# FN: 45
```

Thus, although most of the genes it counts are upregulated are actually increased, 3 are actually false postitives. 


I double checked that the script worked correctly by confirming some of the true positives and false negatives. 

False negatives: 

```
GENE-9308       0.01874
GENE-4481       0.02024
GENE-5707       0.03089
```
In the original simulated_counts.csv, these were all assorted correctly, so the script seems to be working. 

For gene-9308, samples A have values of 
186, 367, and 74. 
Samples B have 
7, 0, and 0. 

Given the fact that this gene is supposed to be unchanged, such low values are surprising. 
I can see how they would be marked as false positives. 
Similarly, GENE-4481 Samples A have values:
68  139	48	
Sample B has values: 
11	10	16


Finally, GENE-5707 has values: 
In Sample A:
98	72	110
In Sample B:	
250	173	240

This one is slightly less obvious, but the samples in B do seem to be slightly more elevated. 


An upregulated gene was GENE-5328. 
This had samples A:
214	205	202
B:
1283	967	443

Similarly, this an accurate call on this makes sense. There is a difference of about 800 per each replicate. 


## DEseq2 Analysis

With Deseq2, I get the output: 

```
# Fitted: 2892 genes
# Uncorrected P-values < 0.05: 195 (6.7%)
# Significant FDR < 0.05: 84 (2.9%)
```

Thus, DEseq2 seems to be less stringent with its false discovery rate and found 84 significantly changed genes. 


The output was: 
```
# TP: 76
# FP: 8
# TN: 2746
# FN: 62
```

So, although DEseq2 could find more true positives, it also generated more false positives at the same time. 

Finally, the False Positives were: 

```
GENE-4481       1.744e-06
GENE-4345       0.0002681
GENE-3790       0.0004268
GENE-5707       0.0005162
GENE-3122       0.0006292
GENE-50 0.002159
GENE-9308       0.00653
GENE-3320       0.02308
```
This includes the 3 genes from edgeR. 


## Comparing DEQ Callers

There are a couple different formulas you could use to assess accuracy. 

If you care about just the accuracy of the changed genes, you can use TP/(TP+FP), or the "precision"

If you care about *how many* of the "real" changes you saw, you can use TP / (TP + FN), the "recall"


You can also calculate an F1 score: 2 × (Precision × Recall) / (Precision + Recall). This gives you an idea a balance how many true changes it finds as well as how accurate it is. 

For edgeR:

Precision = 95.45%
Recall = 58.3% 

F1= 0.36


For DEseq2: 
Precision = 90.47%
Recall = 55.07%

F1= 0.34


Since 1 is a better F1 score, DEseq2 technically has a worse balance of preicison and recall. However, I think it depends what you are priortizing on which you prefer. If you would rather find more upregulated genes and see more of the biological activity on the risk of getting a couple extra false positives (e.g., you will do extensive validation of all genes anyway), DEseq2 might be a better option. 


## Running on a new simulation


I reran the simulation with an N of 6, which is more robust for  and got the new data of: 

```
 Minimum total count: 10
# Library size: 1 million reads
# Replicates: 6
# Total genes: 10000
# Genes with data: 3539
# Genes that changed: 187 (1.9%)
# Changed genes that pass filter: 148 (79.1%)
# Saving design to: simulated_design.csv
# Saving counts to: simulated_counts.csv
```

On this new data, edgeR gives: 

```
 TP: 70
# FP: 2
# TN: 2104
# FN: 28

```

Precision = 97.2%
Recall= 71.4%
F1= .411

While DEseq2 yields: 
```
# TP: 79
# FP: 6
# TN: 2857
# FN: 69
```
Precision= 92.9%
Recall= 53.3%
F1= 0.33


Adding just 3 extra samples increases the recall for edgeR by about 20%! Interesingly, it doesn't help at all for DEseq2, which honestly hasn't increased much in precision either. 

The recall for edgeR is also much better, which makes me think it's a stronger choice overall, especially with enough replicates. 










