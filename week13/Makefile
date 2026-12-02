

#Compare edger data

all: download analyze edgeR_compare edgeR_positives 

download: 
	@echo "Downloading edgeR data..."
	curl -fsSL https://data.biostarhandbook.com/rscript/edger.2026.r > src/edger.r
	@echo "Downloading DESeq2 data..."
	curl -fsSL https://data.biostarhandbook.com/rscript/deseq2.2026.r > src/deseq2.r

analyze:
	@echo "Using edgeR to analyze the data..."
	Rscript src/edger.r -c simulated_counts.csv -d simulated_design.csv
	@echo "Using DESeq2 to analyze the data..."
	Rscript src/deseq2.r -c simulated_counts.csv -d simulated_design.csv

edgeR_compare: 
	@echo "Comparing edgeR data..."
	@Rscript src/evaluate_edger.r --edger-file edger.csv --output edger_classifications.csv
	@echo "Comparing DESeq2 data..."
	@Rscript src/evaluate_edger.r --edger-file deseq2.csv --output deseq2_classifications.csv

edgeR_positives: edgeR_compare
	@echo "Listing positive genes from edgeR..."
	@Rscript src/list_positives.r
	@echo "Listing positive genes from DESeq2..."
	@Rscript src/list_positives.r --input deseq2_classifications.csv








	