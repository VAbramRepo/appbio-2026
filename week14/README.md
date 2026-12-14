# Assignment 14: Generating PCA and Heatmap Plots

## Using this file

Running 
```
Make all
```

Will download the practice design file and underlying count data as csv files. It will then run the Rscript pca.R and heatmap.R to create a PCA plot and heatmap, respectively, of the data. 

``` 
make pca
```
and 
``` 
make heatmap
```
can create these plots individually. 


## Generating a PCA plot of sample data

The given design file contains 3 samples in two different groups of *Staphylococcus aureus*: No treatment (NT), and NaP (sodium propionate treatment). 

To generate the Rscript, I used the prompt: 
```Using the counts.csv
 design.csv
 Makefile
 README.MD
 attached counts and design files, create an Rscript called pca.R. This rescript will use the package PCAtools to create a PCA plot
 ```


 Although this prompt could have been a bit less vague, the resulting Rscript seemed to work pretty well. Some things I noted in the automatic script was: 

 - Removal of low-variance genes is set to 0.1 for the REMOVE_VAR variable in PCATOOLS. This removes the lowest 10% of variables ranked by variance and should reduce noise levels, and seems to be pretty standard for PCAtools
 - Library size is normalized by log2 transformation
 - Genearlly, just a log2 transformation is OK but can still skew towards low count genes. From what I can tell, a lot of people prefer using DESEQ and vst/rlog



 ![pca plot](pca.png)

The resulting PCA plot shows distinct variation among the treatments. 53% of sample difference is explained by PC1, which also distinctly separates the NT from NaP groups. The 16% of variation on the y-axis shows a bit of variation within the two treatments. In particular, sample 3 of the control seems to vary a lot from the others and isn't clustered as closely, suggesting it might be a bit of an outlier compared to the others. 

It seems there is distinct variation across the treatments, and though there is some variation within the groups, overall, samples within a group cluster tightly together. I think this is a pretty convincing PCA and an experiment that shows biological variation. 

I also attempted to add on a loadings plot ("can you create a second graph that shows a loadings plots for the PCA") that would show the genes that contributed the most to the PCA analysis. However, without annotation of the gene names, it frankly just looks ugly and doesn't add any useful ifnormation. 

![loadingspca](pca_with_loadings.png)









