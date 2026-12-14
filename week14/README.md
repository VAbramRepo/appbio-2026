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

I also attempted to add on a loadings plot ("can you create a second graph that shows a loadings plots for the PCA") that would show the genes that contributed the most to the PCA analysis. However, without annotation of the gene names, it frankly just looks ugly and doesn't add any useful information, so I'm not sure it's a direct improvement. It could be useful in some scenarios, though!

![loadingspca](pca_with_loadings.png)

I created a version of the PCA chart that has VST-normalized data instead. (Prompt: "I would like a second R script calle pca_vst.R that uses DESEQ to calculate the vst instead of log2 transformation. Otherwise, I want this script to be very similar and product the same outputs as pca.r")

![vcanorm](pca_vst.png)
![log2pca](pca.png)

This reduced the percent of variation explained by PC1 and did seem to shift NaP2 closer to other samples in its group, but may have at the same time shifted the control samples further apart. It doesn't seem to cause a very signficant change for distinct data like this, but could be more important if there is less clearly different groups. 


## Generating a Heatmap

I used the prompt 
```
 would like a new Rscript that generates a heatmap, using z-scores, of only differentially expressed genes from counts.csv
 data. Use edgeR to determine DEGS and create an output deg.csv. Then, use the DEGs with package pheatmap to create a heatmap
 ```

 I struggled a bit with getting the ai to do what I wanted. First, it attempted to annotate every single gene name, so I had to ask it to remove annotations and only annotate "the most consistently upregulated genes across replciates? this means the least variation from the average of that group for that genes". 

 It still struggled with this, and at first didn't want to annotate the gene names and overlapped text when it did. It then tried to change the clustering patterns to look uglier" when I asked "can the gene annotations be staggered so text does not overlap". Finally, with the prompt "I would like the clustering to be the same as it was before--I only want the gene labels moved to be legible" I got what I was initally thinking of--the same clustering patten, but non-overlapping labels. 

 The ai chose to do TMM normalized log-CPM values, which seems to be a reasonable choice for heatmaps.

 ![heatmap](heatmap.png)

That said, I do find the results of the heatmap to be interesting, but perhaps not the most convincing. There is a clear separation between control and treatment groups. About half the genes that are upregulated in the NT group are downregulated in the NAP treatment group. However, across the 3 replicates, thwere is a decent amount of variation. For example NT3 shows stong upregulation of genes in the center of the histogram that isn't shared by the other two replicates. 

Other than choosing which genes to annotate and highlight to readers, I wasn't sure of a way to improve the heatmap over the example by much. 

The main benefit is that the package I used allows for easy switching out of clustering patterns. The default is complete, which uses the max difference of elements of clusters, while ward.d minimizes within cluster variation, or average, which uses a bottom up Unweighted Pair Group Method with Arithmetic Mean approach. 

![heatmap](heatmap.png)
![heatmap_average](heatmap_average.png)
![heatmap_ward](heatmap_ward.D.png)

While they have similar overall patterns, the different clustering methods tell slightly different stories. For example, the WARD.d clustering method really highlights how different control sample 3 is. 



