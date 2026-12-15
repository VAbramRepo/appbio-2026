
DESIGN = data/design.csv

COUNTS= data/counts.csv



#----------------------------

help: 
	@echo See README.md documentation for available targets

all: 
	download DEG enrichment plot rcluster rplot 


download:
	@echo Downloading example data...
	mkdir -p data
	@curl https://data.biostarhandbook.com/data/design.airway.2026.csv -o $(DESIGN)
	@curl https://data.biostarhandbook.com/data/gene_counts.airway.2026.csv -o $(COUNTS)

DEG: 
	@echo Differeniatal gene analysis with EdegR
	mkdir -p src 
	Rscript src/edger.r

enrichment:
	@echo GSEA using fgsea... 
	Rscript src/fgsea.r

plot: 
	@echo Creating a plot for enriched pathways...
	Rscript src/fgsea_lollipop.r

rcluster:
	@echo GSEA using rcluster... 
	Rscript src/rcluster.r 

rplot:
	@echo Creating a plot for top 20 enrichment ontologies from rclusterprofiler...
	Rscript src/rcluster_lollipop.r

gsea: 
	Rscript src/gsea_angiogenesis.r


