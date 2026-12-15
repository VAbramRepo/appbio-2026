# Assignment 15: Gene Enrichment 

## Using this Makefile

As always, running 
``` 
make all
```

completes the entire workflow, downloading the background data, calculating differentially expressed genes using edgeR, and then plotting gene ontology enriched pathways using fgsea and the more complicated rclusterProfiler packages. The resulting enriched pathways are plotted as lollipop charts.  

| Coommand | Function |
| :--- | -----------------------------------: |
| download | downloads RNA-seq airway example data with control vs dexamethasone treated airways smooth muscle cells |
| DEG | Uses edgeR to calculate differentially expressed genes
 enrichment | uses fgsea to create the fgsea.csv output of regulated pathways
| plot | creates a lollipop plot for enriched patways
| rcluster | Uses rclusterProfiler to calculate GSEA 
| rplot | reates a lollipop plot for enrichmed patways from rclusterProfiler
| gsea | creates an enrichment plot for a specific gene ontology term to see the calculation and distribution of genes driving the term's significance

## Calculating DEGS with edgeR

The initial dataset yields 2687 differentially regulated genes out of 13688 fitted genes that pass the FDR of 0.05. 

- Low genes with expression less than 10 counts are filtered out 
- Trimmed Mean of M-values normalization is used to scale for library sizes
- It is set to use the QLF method, which is a genearlized linear model technique which tends to be more strict with FDRs


## Using rcluster and fgsea to annotate functional pathways 

Because different Gene Ontology packages can produce different results due to different depth of annotation, I used two different R packages: fgsea and rclusterProfiler. The 2nd allegedly builds upon the first. 

For fgsea, it uses the Molecular Signatures Database (MSigDB) MSigDB package for annotation of genes with just the Hallmark annotations, which yeilded 50 different pathways characterized by a NES value. 

Plotted, this looks like: 

![plot](data/fgsea_lollipop.png)

where "significance" is determined by a normalized enrichment score value. 

With clusterProfiler, output was significantly larger and included 963 different terms. This is largely due to clusterprofiler pulling from a much less curated list of pathways than the Hallmark set used in fgsea. It also tends to have more detailed and heirarchical terms. Additionally, because clusterProfiler is set to do enrichGo, this is an overrepresentation analysis--it calculates the percentage of genes that show differentiatal expression per category. In the lollipop plot, which was set to just the top 20 most significant enrichments it also plots by gene ratio (the percentage of genes in a pathway that show change)

![clusterprofiler](data/rcluster_lollipop.png)

## Key Results

As expected, the two different enrichment methods show a good deal of difference but share some common themes. For example, "actin skeleton organiation" and "mitotic spindle" could share similar responses. 

A majority of the clusterProfiler results are related to blood vessel reorganization, such as 'blood vessel development" "circulartory system process" and "blood circulation." A number of others are related to cell juntions , such as "cell-subtrate adhesion", "cell-matrix adhesion", and "regulation of cell adhesion". Admittedly, some of these are a bit vague and repetitive. However, it does make sense that lung-related cells would mount strong changes in circulation. Additionally, dexamethasone is thought to reduce inflammation. 

Weirdly enough, the fgsea results conflict in the angiogenesis side of enrichment--in the clusterProfiler graph, angiogenesis is upregulated in dexamethasone treated cells, while in the fgsea plot, this pathway is downregulated. In general, the fgsea result is more broad and perhaps easier to interpret, but doesn't necessarily make sense. If dexamethasone is supposed to reduce inflammatory response, it is surprising that there is upregulation in pathways such as complement and Tnfa Signaling via Nfkb, though I suppose it could be changes in regulatory elements. Some of the downregulated pathways include interferon alpha, mrtorc signalling, and p53, which could in theory be anti-inflammatory. However, I do see how pathway annotation can both be very helpful but also fickle depending on how it's done. I think the fgsea result is easier to interpret but is less computationally sound and pulls from less sources, so it's difficult to say which I'd prefer. 


