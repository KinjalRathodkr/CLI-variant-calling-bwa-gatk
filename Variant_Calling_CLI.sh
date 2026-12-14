#!/usr/bin/env bash
set -euo pipefail

# 1. System tools (run once if not already installed)
# sudo apt update && sudo apt install -y fastqc fastp bwa samtools wget unzip openjdk-21-jdk

WORKDIR="${PWD}/variant_calling_cli_run"
REF_DIR="${WORKDIR}/Ecoli_Ref_files/Indexing"
mkdir -p "${WORKDIR}/raw_data" \
         "${WORKDIR}/Data_quality/Fastp" \
         "${WORKDIR}/trimmed_QC_data" \
         "${REF_DIR}" \
         "${WORKDIR}/Alignment" \
         "${WORKDIR}/Mark_duplicates" \
         "${WORKDIR}/results" \
         "${WORKDIR}/Annotation"

# 2. Download raw reads (SRR2584866) and place E. coli K-12 MG1655 reference FASTA
# Reference page: https://www.ncbi.nlm.nih.gov/datasets/genome/GCF_000005845.2/
# Place GCF_000005845.2_ASM584v2_genomic.fna inside "${REF_DIR}" before running alignment.
fasterq-dump SRR2584866 -O "${WORKDIR}/raw_data"
ls -lh "${WORKDIR}/raw_data"

REF_FASTA="${REF_DIR}/GCF_000005845.2_ASM584v2_genomic.fna"

# 3. Raw read QC, trimming with fastp, and post-trim QC
fastqc "${WORKDIR}/raw_data/"*.fastq -o "${WORKDIR}/Data_quality"

fastp \
  -i "${WORKDIR}/raw_data/SRR2584866_1.fastq" \
  -I "${WORKDIR}/raw_data/SRR2584866_2.fastq" \
  -o "${WORKDIR}/Data_quality/Fastp/trimmed_SRR2584866_1.fastq" \
  -O "${WORKDIR}/Data_quality/Fastp/trimmed_SRR2584866_2.fastq"

fastqc "${WORKDIR}/Data_quality/Fastp/"*.fastq -o "${WORKDIR}/trimmed_QC_data"

# 4. Index reference genome and align reads with BWA-MEM
bwa index "${REF_FASTA}"

bwa mem -t 2 \
  -R '@RG\tID:SRR2584866\tSM:Ara-3_50000_gen_clone\tPL:ILLUMINA\tLB:REL11365' \
  "${REF_FASTA}" \
  "${WORKDIR}/Data_quality/Fastp/trimmed_SRR2584866_1.fastq" \
  "${WORKDIR}/Data_quality/Fastp/trimmed_SRR2584866_2.fastq" \
  > "${WORKDIR}/Alignment/SRR2584866_aligned.sam"

# 5. Convert SAM to BAM, sort, and index with SAMtools
samtools view -bS "${WORKDIR}/Alignment/SRR2584866_aligned.sam" > "${WORKDIR}/Alignment/SRR2584866_aligned.bam"
samtools sort "${WORKDIR}/Alignment/SRR2584866_aligned.bam" -o "${WORKDIR}/Alignment/SRR2584866_aligned_sorted.bam"
samtools index "${WORKDIR}/Alignment/SRR2584866_aligned_sorted.bam"

# 6. Activate GATK conda environment (run interactively before gatk commands)
# conda create -n gatk gatk4 -c bioconda -c conda-forge
# conda activate gatk

# Prepare FASTA .fai and .dict files for GATK
samtools faidx "${REF_FASTA}"
gatk CreateSequenceDictionary -R "${REF_FASTA}" -O "${REF_DIR}/GCF_000005845.2_ASM584v2_genomic.dict"

# Mark duplicates and index deduplicated BAM
gatk MarkDuplicates \
  -I "${WORKDIR}/Alignment/SRR2584866_aligned_sorted.bam" \
  -O "${WORKDIR}/Mark_duplicates/SRR2584866_dedup.bam" \
  -M "${WORKDIR}/Mark_duplicates/SRR2584866_markdup_metrics.txt"

samtools index "${WORKDIR}/Mark_duplicates/SRR2584866_dedup.bam"

# 7. Call variants with GATK HaplotypeCaller and separate SNPs / INDELs
gatk HaplotypeCaller \
  -R "${REF_FASTA}" \
  -I "${WORKDIR}/Mark_duplicates/SRR2584866_dedup.bam" \
  -O "${WORKDIR}/results/SRR2584866_raw_variant.vcf"

gatk SelectVariants \
  -R "${REF_FASTA}" \
  -V "${WORKDIR}/results/SRR2584866_raw_variant.vcf" \
  --select-type-to-include SNP \
  -O "${WORKDIR}/results/SRR2584866_SNPs.vcf"

gatk SelectVariants \
  -R "${REF_FASTA}" \
  -V "${WORKDIR}/results/SRR2584866_raw_variant.vcf" \
  --select-type-to-include INDEL \
  -O "${WORKDIR}/results/SRR2584866_INDELs.vcf"

# 8. Variant annotation with snpEff (requires Java 21; check exact DB name first)
# snpEff databases | grep -i MG1655
# snpEff download <exact_mg1655_db_name>
sed 's/^NC_000913.3/Chromosome/' "${WORKDIR}/results/SRR2584866_raw_variant.vcf" \
  > "${WORKDIR}/results/SRR2584866.fixed.vcf"

# snpEff <exact_mg1655_db_name> "${WORKDIR}/results/SRR2584866.fixed.vcf" \
#   > "${WORKDIR}/Annotation/SRR2584866_raw_variant_annotated.vcf"