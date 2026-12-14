
DESIGN=design.csv
COUNTS=counts.csv

#------------------------------------------------------------
all: download pca pca_vst heatmap


download:
	@echo Downloading csv files for the project...
	curl -fL https://data.biostarhandbook.com/data/design.mrsa.2026.csv -o $(DESIGN)
	curl -fL https://data.biostarhandbook.com/data/gene_counts.mrsa.2026.csv -o $(COUNTS)

pca: 
	@echo Making a pca plot with log2 tranformation...
	Rscript src/pca.R

pca_vst:
	@echo Making a pca plot with VST transformation...
	Rscript src/pca_vst.R

heatmap: 
	@echo Creating a heatmap of DE genes...
	Rscript src/heatmap.R
