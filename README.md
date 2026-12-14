# CLI-variant-calling-bwa-gatk
Command-line NGS variant calling and annotation workflow using FastQC, fastp, BWA, SAMtools, GATK, and snpEff.

# Command-Line Variant Calling & Annotation Workflow (BWA, SAMtools, GATK, snpEff)

## Overview
Step-by-step command-line bioinformatics workflow for aligning paired-end reads to a reference genome, calling SNPs and INDELs with GATK, and annotating variants with `snpEff`, demonstrated using *Escherichia coli* str. K-12 substr. MG1655 (`GCF_000005845.2`) and `SRR2584866`.

## Files in This Repository
- `Variant_Calling_CLI.sh` — End-to-end shell script covering read retrieval, QC/trimming, BWA alignment, SAMtools BAM processing, GATK duplicate marking/variant calling/selection, and `snpEff` annotation preparation.
- `.gitignore` — Excludes large sequencing reads, alignments (`.sam`/`.bam`/`.bai`), variant calls (`.vcf`), reference sequences/indexes, and QC files.

## Prerequisites
- Linux/Bash shell with Conda (`gatk` environment)
- CLI tools: `sra-toolkit` (`fasterq-dump`), `fastqc`, `fastp`, `bwa`, `samtools`, `gatk` (GATK4), and `snpEff`
- Java 21 (`openjdk-21-jdk`) if running `snpEff` versions that require Java 21
- Reference genome FASTA (`GCF_000005845.2_ASM584v2_genomic.fna`)

This repository documents a command-line NGS variant-calling and annotation workflow; raw reads, BAM/VCF files, reference genomes, and snpEff databases are not stored in Git.

Verify the exact database name from snpEff databases | grep -i MG1655 and check chromosome naming (NC_000913.3 vs. Chromosome) before running variant annotation.

## How to Run
1. Place the *E. coli* K-12 MG1655 reference FASTA file in your reference directory and activate your GATK environment.
2. Run the script:

```bash
conda activate gatk
bash Variant_Calling_CLI.sh
