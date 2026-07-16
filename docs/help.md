methylpy 1.4.7-r1

Purpose:
  Methylpy runtime for bisulfite/NOMe-seq alignment, allc, BigWig, and DMR.

Usage:
  taf-methylpy -- --help
  taf-methylpy -- --version
  taf-methylpy methylpy <subcommand> [options]
  taf-methylpy <packaged-command> [options]

Why the explicit methylpy command:
  TAFFISH command mode treats a leading non-option word as a container
  executable. Use "taf-methylpy methylpy DMRfind ..." for upstream
  subcommands, rather than "taf-methylpy DMRfind ...".

Core workflows:
  taf-methylpy methylpy build-reference \
    --input-files genome.fa --output-prefix indexes/genome \
    --aligner bowtie2 --num-procs 8

  taf-methylpy methylpy single-end-pipeline \
    --read-files reads.fastq.gz --sample sample1 \
    --forward-ref indexes/genome_f --reverse-ref indexes/genome_r \
    --ref-fasta genome.fa --path-to-output results/ --num-procs 8

  taf-methylpy methylpy paired-end-pipeline \
    --read1-files sample_R1.fastq.gz --read2-files sample_R2.fastq.gz \
    --sample sample1 --forward-ref indexes/genome_f \
    --reverse-ref indexes/genome_r --ref-fasta genome.fa \
    --path-to-output results/ --num-procs 8

  taf-methylpy methylpy DMRfind \
    --allc-files allc_control.tsv.gz allc_treated.tsv.gz \
    --samples control treated --output-prefix comparison --mc-type CGN

  taf-methylpy methylpy allc-to-bigwig \
    --allc-file allc_sample.tsv.gz --output-file sample.mCG.bw \
    --ref-fasta genome.fa --mc-type CGN --bin-size 100

Upstream subcommands:
  build-reference          Build Bowtie/Bowtie2/minimap2 converted indexes.
  single-end-pipeline      Process single-end bisulfite or NOMe-seq reads.
  paired-end-pipeline      Process paired-end bisulfite or NOMe-seq reads.
  call-methylation-state   Call allc records from an aligned BAM.
  bam-quality-filter       Filter BAM reads by mapping/methylation criteria.
  DMRfind                  Identify differentially methylated regions.
  reidentify-DMR           Rebuild DMRs from an earlier DMS result.
  merge-allc               Merge counts across allc files.
  index-allc               Create methylpy allc indexes.
  filter-allc              Filter allc files by context/coverage/chromosome.
  test-allc                Apply methylpy's binomial methylation test.
  add-methylation-level    Annotate regions with allc methylation levels.
  allc-to-bigwig           Bin allc methylation and write standard BigWig.

Packaged dependency commands:
  bowtie, bowtie-build     Bowtie 1 backend.
  bowtie2, bowtie2-build   Default Bowtie 2 backend.
  minimap2                 Alternative alignment backend.
  cutadapt                 Read trimming.
  samtools                 FASTA/BAM indexing, sorting, merging, and mpileup.
  bgzip, tabix             Block compression and allc indexing.
  java, /picard.jar        Picard 3.4.0 duplicate removal runtime.
  wigToBigWig              Methylpy-compatible pyBigWig conversion adapter.

Important options and boundaries:
  --aligner must match the backend used to build the _f/_r reference.
  Upstream booleans take values, for example --trim-reads False.
  Picard is available at /picard.jar; no separate download is needed.
  Picard defaults to -Xmx20g; use --java-options=-Xmx4g when appropriate.
  No genome, reference index, reads, BAM, allc file, or database is embedded.
  Runtime networking is not required; provide all analysis inputs locally.
  Large runs need substantial temporary disk and study-specific memory/CPU.
  The BigWig adapter covers methylpy's three-argument call and common sorted
  bedGraph/fixedStep/variableStep input, not all standalone UCSC flags.
  Native container platforms are linux/amd64 and linux/arm64.

Key outputs:
  Pipelines write BAM, allc, indexes, and logs under --path-to-output.
  DMR and BigWig commands honor --output-prefix and --output-file.

Detailed documentation:
  taf-methylpy methylpy <subcommand> --help
  https://github.com/taffish/methylpy
  https://github.com/yupenghe/methylpy

Wrapper options:
  taf-methylpy --help       Show this TAFFISH help.
  taf-methylpy --version    Show TAFFISH wrapper version.
  taf-methylpy --compile    Print generated shell code.
