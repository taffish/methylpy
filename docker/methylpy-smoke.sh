#!/bin/sh
set -eu

mode="${1:-}"
tmp="/tmp/taf-methylpy-${mode}-$$"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

make_reference() {
    mkdir -p "$tmp"
    python - "$tmp/reference.fa" <<'PY'
import random
import sys

random.seed(1729)
sequence = "".join(random.choice("ACGT") for _ in range(1600))
with open(sys.argv[1], "w") as handle:
    handle.write(">chr1\n")
    for start in range(0, len(sequence), 80):
        handle.write(sequence[start:start + 80] + "\n")
PY
}

case "$mode" in
  identity)
    test "$(methylpy --version)" = "1.4.7"
    methylpy --help 2>&1 | grep -F "single-end-pipeline" >/dev/null
    methylpy --help 2>&1 | grep -F "paired-end-pipeline" >/dev/null
    methylpy --help 2>&1 | grep -F "DMRfind" >/dev/null
    methylpy --help 2>&1 | grep -F "allc-to-bigwig" >/dev/null
    python - <<'PY'
import importlib.metadata as md
import os
import methylpy
import numpy
import pyBigWig
import pysam
import scipy

assert methylpy.__version__ == "1.4.7"
assert md.version("methylpy") == "1.4.7"
rms = os.path.join(os.path.dirname(methylpy.__file__), "run_rms_tests.out")
assert os.path.isfile(rms) and os.access(rms, os.X_OK)
PY
    cutadapt --version >/dev/null
    bowtie --version 2>&1 | grep -F "version" >/dev/null
    bowtie2 --version 2>&1 | grep -F "version" >/dev/null
    minimap2 --version 2>&1 | grep -E '^[0-9]+[.][0-9]+' >/dev/null
    samtools --version 2>&1 | grep -F "samtools" >/dev/null
    bgzip --version 2>&1 | grep -F "bgzip" >/dev/null
    tabix --version 2>&1 | grep -F "tabix" >/dev/null
    java -version 2>&1 | grep -F "17." >/dev/null
    wigToBigWig --version | grep -Fx "wigToBigWig compatibility helper 1.0" >/dev/null
    test -s /picard.jar
    ;;
  build-reference-bowtie1|build-reference-bowtie2|build-reference-minimap2)
    make_reference
    if [ "$mode" = "build-reference-bowtie1" ]; then
      aligner="bowtie"
    else
      aligner="${mode#build-reference-}"
    fi
    cd "$tmp"
    methylpy build-reference \
      --input-files reference.fa \
      --output-prefix converted \
      --aligner "$aligner" \
      --num-procs 1
    case "$aligner" in
      bowtie) test -s converted_f.1.ebwt; test -s converted_r.1.ebwt ;;
      bowtie2) test -s converted_f.1.bt2; test -s converted_r.1.bt2 ;;
      minimap2) test -s converted_f.mmi; test -s converted_r.mmi ;;
    esac
    ;;
  allc)
    mkdir -p "$tmp"
    cd "$tmp"
    printf 'chr1\t10\t+\tCGN\t2\t3\t1\nchr1\t20\t+\tCGN\t1\t2\t1\n' > a.tsv
    printf 'chr1\t10\t+\tCGN\t1\t2\t1\nchr1\t30\t-\tCGN\t3\t4\t1\n' > b.tsv
    methylpy merge-allc --allc-files a.tsv b.tsv \
      --output-file merged.tsv --compress-output False
    test -s merged.tsv
    grep -F 'chr1' merged.tsv >/dev/null
    methylpy index-allc --allc-files merged.tsv
    test -s merged.tsv.idx
    methylpy filter-allc --allc-files merged.tsv --output-files filtered.tsv \
      --mc-type CGN --min-cov 1 --compress-output False
    test -s filtered.tsv
    python - <<'PY'
from methylpy.utilities import bgzip_allc_file
bgzip_allc_file("filtered.tsv")
PY
    test -s filtered.tsv.bgz
    test -s filtered.tsv.bgz.tbi
    ;;
  bigwig)
    make_reference
    cd "$tmp"
    printf 'chr1\t10\t+\tCGN\t2\t4\t1\nchr1\t20\t+\tCGN\t3\t4\t1\n' > allc.tsv
    methylpy allc-to-bigwig \
      --allc-file allc.tsv \
      --output-file methylation.bw \
      --ref-fasta reference.fa \
      --mc-type CGN \
      --bin-size 25 \
      --remove-chr-prefix False
    test -s methylation.bw
    python - <<'PY'
import pyBigWig

with pyBigWig.open("methylation.bw") as handle:
    assert handle.chroms() == {"chr1": 1600}
    values = handle.values("chr1", 0, 25)
    assert any(value == value for value in values)
PY
    ;;
  picard)
    mkdir -p "$tmp"
    cd "$tmp"
    python - <<'PY'
import pysam
from methylpy.call_mc_se import remove_clonal_bam

header = {"HD": {"VN": "1.6", "SO": "coordinate"}, "SQ": [{"SN": "chr1", "LN": 500}]}
with pysam.AlignmentFile("input.bam", "wb", header=header) as output:
    for index in range(2):
        read = pysam.AlignedSegment()
        read.query_name = f"read{index}"
        read.query_sequence = "ACGT" * 12 + "AC"
        read.flag = 0
        read.reference_id = 0
        read.reference_start = 100
        read.mapping_quality = 60
        read.cigar = [(0, 50)]
        read.query_qualities = pysam.qualitystring_to_array("I" * 50)
        output.write(read)
removed = remove_clonal_bam(
    "input.bam", "deduplicated.bam", "metrics.txt",
    path_to_picard="", java_options="-Xmx256m"
)
assert removed == 1
PY
    test -s deduplicated.bam
    test -s metrics.txt
    grep -F 'READ_PAIRS_EXAMINED' metrics.txt >/dev/null
    ;;
  trim)
    mkdir -p "$tmp"
    cd "$tmp"
    printf '@r1\nACGTACGTACGTAGATCGGAAGAGC\n+\nIIIIIIIIIIIIIIIIIIIIIIIII\n' > reads.fastq
    python - <<'PY'
from methylpy.call_mc_se import quality_trim

quality_trim(["reads.fastq"], ["trimmed.fastq"], min_read_len=8)
PY
    test -s trimmed.fastq
    grep -F '@r1' trimmed.fastq >/dev/null
    ;;
  pipeline-se)
    make_reference
    cd "$tmp"
    python - <<'PY'
from pathlib import Path

sequence = "".join(line.strip() for line in Path("reference.fa").read_text().splitlines()[1:])
read = sequence[300:400]
Path("reads.fastq").write_text(f"@read1\n{read}\n+\n{'I' * len(read)}\n")
PY
    methylpy build-reference --input-files reference.fa \
      --output-prefix converted --aligner bowtie2 --num-procs 1
    methylpy single-end-pipeline \
      --read-files reads.fastq \
      --sample smoke \
      --forward-ref converted_f \
      --reverse-ref converted_r \
      --ref-fasta reference.fa \
      --path-to-output "$tmp/" \
      --trim-reads False \
      --remove-clonal False \
      --check-dependency True \
      --num-procs 1 \
      --min-mapq 0 \
      --remove-chr-prefix False \
      --generate-mpileup-file False \
      --compress-output False
    test -s smoke_processed_reads.bam
    test -s allc_smoke.tsv
    grep -F 'chr1' allc_smoke.tsv >/dev/null
    ;;
  pipeline-pe)
    make_reference
    cd "$tmp"
    python - <<'PY'
from pathlib import Path

sequence = "".join(line.strip() for line in Path("reference.fa").read_text().splitlines()[1:])
fragment = sequence[300:550]
read1 = fragment[:100]
read2 = fragment[-100:].translate(str.maketrans("ACGT", "TGCA"))[::-1]
Path("reads_R1.fastq").write_text(f"@read1/1\n{read1}\n+\n{'I' * len(read1)}\n")
Path("reads_R2.fastq").write_text(f"@read1/2\n{read2}\n+\n{'I' * len(read2)}\n")
PY
    methylpy build-reference --input-files reference.fa \
      --output-prefix converted --aligner bowtie2 --num-procs 1
    methylpy paired-end-pipeline \
      --read1-files reads_R1.fastq \
      --read2-files reads_R2.fastq \
      --sample smoke \
      --forward-ref converted_f \
      --reverse-ref converted_r \
      --ref-fasta reference.fa \
      --path-to-output "$tmp/" \
      --trim-reads False \
      --remove-clonal False \
      --check-dependency True \
      --num-procs 1 \
      --min-mapq 0 \
      --remove-chr-prefix False \
      --generate-mpileup-file False \
      --compress-output False
    test -s smoke_processed_reads.bam
    test -s allc_smoke.tsv
    grep -F 'chr1' allc_smoke.tsv >/dev/null
    ;;
  dmr)
    mkdir -p "$tmp"
    cd "$tmp"
    : > allc_A.tsv
    : > allc_B.tsv
    for position in 10 20 30 40 50; do
      printf 'chr1\t%s\t+\tCGN\t10\t10\t1\n' "$position" >> allc_A.tsv
      printf 'chr1\t%s\t+\tCGN\t0\t10\t0\n' "$position" >> allc_B.tsv
    done
    methylpy DMRfind \
      --allc-files allc_A.tsv allc_B.tsv \
      --samples A B \
      --output-prefix tiny \
      --mc-type CGN \
      --num-procs 1 \
      --num-sims 20 \
      --min-tests 5 \
      --min-num-dms 1 \
      --min-cluster 1 \
      --dmr-max-dist 100 \
      --mc-max-dist 100 \
      --seed 1
    test -s tiny_rms_results.tsv.gz
    gzip -cd tiny_rms_results.tsv.gz | grep -F 'chr1' >/dev/null
    ;;
  *)
    echo "usage: $0 {identity|build-reference-bowtie1|build-reference-bowtie2|build-reference-minimap2|allc|bigwig|picard|trim|pipeline-se|pipeline-pe|dmr}" >&2
    exit 2
    ;;
esac
