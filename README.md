# methylpy

methylpy calls methylation from bisulfite sequencing reads and identifies differentially methylated regions across samples.

methylpy is developed by the [methylpy project](https://github.com/yupenghe/methylpy). [TAFFISH](https://taffish.com) maintains this package and its container images.

> If you find TAFFISH useful in your research, please [cite our paper](https://doi.org/10.1093/bioinformatics/btag825).

**TAFFISH Tool** · `methylpy` · `1.4.7-r1`

📖 **Documentation** — Find installation instructions and package help on [TAFFISH Hub](https://taffish.github.io/en/apps/methylpy/1.4.7-r1/).\
📦 **Container images** — Available on [Docker Hub](https://hub.docker.com/r/taffish/methylpy) and [GHCR](https://github.com/taffish/methylpy/pkgs/container/methylpy).

**[Installation](#installation) · [Data and Databases](#data-and-databases) · [Quick Start](#quick-start) · [Usage](#usage) · [Inputs and Outputs](#inputs-and-outputs) · [Technical Details](#technical-details) · [Citation](#license-and-citation)**

## What's Included

**methylpy 1.4.7** provides `methylpy` for methylation analysis. Put the program name before its subcommands, such as `DMRfind`. Companion commands can also be selected after the launcher.

- **Read processing and mapping** include `cutadapt`, `bowtie`, `bowtie-build`, `bowtie2`, `bowtie2-build` and `minimap2`.
- **Alignment and indexing** tools include `samtools`, `bgzip`, `tabix` and Picard 3.4.0 at `/picard.jar`.
- **Track export** uses a `wigToBigWig` adapter for methylpy's three-argument interface. It supports only a subset of UCSC options.

Reference genomes and indexes are separate inputs.

## Installation

New to TAFFISH? [Install TAFFISH](https://github.com/taffish/taffish-docs/blob/main/en/quick-start.en.md#install-taffish) and prepare a supported container backend first.

Container platforms: `linux/amd64`, `linux/arm64`.

```sh
taf update
taf install methylpy 1.4.7-r1
```

## Data and Databases

### Resources, Databases, and Platform

- native platforms: `linux/amd64` and `linux/arm64`
- external database: none
- user-supplied resources: genome FASTA, converted indexes, reads/BAM/allc data
- runtime network: not required
- temporary storage: potentially large; alignment and methylation calling can
  create substantial split, SAM, BAM, mpileup, and sorting files
- memory: study dependent; Picard's upstream default heap is 20 GB

For large datasets, place the working directory and any backend-mounted temp
directory on storage with sufficient free space. Production DMR runs may be
CPU-intensive because permutation count is a direct analysis parameter.

## Quick Start

Put the reference FASTA in `genome.fa` and create a writable `indexes/` directory.

```sh
taf-methylpy-v1.4.7-r1 methylpy build-reference  --input-files genome.fa  --output-prefix indexes/genome  --aligner bowtie2  --num-procs 8
```

Check `indexes/` for the two Bowtie 2 index prefixes, `genome_f` and `genome_r`.

## Usage

Access the default upstream command:

```sh
taf-methylpy -- --help
taf-methylpy -- --version
```

Methylpy uses subcommands. Because TAFFISH automatic command mode treats a
leading non-option word as an executable, use the explicit container command in
workflow invocations:

```sh
taf-methylpy methylpy build-reference --help
taf-methylpy methylpy single-end-pipeline --help
taf-methylpy methylpy DMRfind --help
```

#### Build a converted reference

```sh
taf-methylpy methylpy build-reference \
  --input-files genome.fa \
  --output-prefix indexes/genome \
  --aligner bowtie2 \
  --num-procs 8
```

This creates forward- and reverse-converted FASTA indexes with `_f` and `_r`
prefixes. Select `bowtie`, `bowtie2`, or `minimap2` with `--aligner`, and use the
same backend for reference construction and read processing.

#### Single-end processing

```sh
taf-methylpy methylpy single-end-pipeline \
  --read-files reads.fastq.gz \
  --sample sample1 \
  --forward-ref indexes/genome_f \
  --reverse-ref indexes/genome_r \
  --ref-fasta genome.fa \
  --path-to-output results/ \
  --aligner bowtie2 \
  --num-procs 8
```

#### Paired-end processing

```sh
taf-methylpy methylpy paired-end-pipeline \
  --read1-files sample_R1.fastq.gz \
  --read2-files sample_R2.fastq.gz \
  --sample sample1 \
  --forward-ref indexes/genome_f \
  --reverse-ref indexes/genome_r \
  --ref-fasta genome.fa \
  --path-to-output results/ \
  --aligner bowtie2 \
  --num-procs 8
```

The pipeline defaults to trimming reads and generating allc output. Upstream
boolean arguments take explicit values such as `--trim-reads False` rather than
acting as flag-only switches.

#### Remove PCR duplicates

Picard is available at the upstream default lookup path `/picard.jar`, so no
extra mount or download is needed:

```sh
taf-methylpy methylpy single-end-pipeline \
  ... \
  --remove-clonal True \
  --java-options=-Xmx4g
```

Upstream defaults `--java-options` to `-Xmx20g`. Override it when the container
has less memory. Supplying `--path-to-picard /` is valid but unnecessary in this
image.

#### Find DMRs

```sh
taf-methylpy methylpy DMRfind \
  --allc-files allc_control.tsv.gz allc_treated.tsv.gz \
  --samples control treated \
  --output-prefix comparison \
  --mc-type CGN \
  --num-procs 8
```

For biological replicates, use `--sample-category` to assign samples to groups.
`--num-sims`, coverage thresholds, distance limits, and significance settings
are scientific parameters and should be chosen for the study design.

#### Convert allc to BigWig

```sh
taf-methylpy methylpy allc-to-bigwig \
  --allc-file allc_sample1.tsv.gz \
  --output-file sample1.mCG.bw \
  --ref-fasta genome.fa \
  --mc-type CGN \
  --bin-size 100
```

`samtools faidx` is run automatically when `<genome.fa>.fai` is absent. The
result is a standard BigWig file; temporary bedGraph/chrom-size files are
removed by methylpy after conversion.

#### Allc utilities

```sh
taf-methylpy methylpy merge-allc --help
taf-methylpy methylpy index-allc --help
taf-methylpy methylpy filter-allc --help
taf-methylpy methylpy test-allc --help
taf-methylpy methylpy add-methylation-level --help
taf-methylpy methylpy reidentify-DMR --help
```

Packaged dependency commands remain directly accessible through automatic
command mode when debugging or preparing inputs:

```sh
taf-methylpy samtools faidx genome.fa
taf-methylpy bowtie2 --version
taf-methylpy cutadapt --help
```

### TAFFISH help

```sh
taf-methylpy-v1.4.7-r1 --help
```

See [this release on TAFFISH Hub](https://taffish.github.io/en/apps/methylpy/1.4.7-r1/) for the original help and, where available, structured guides, parameters and command previews.

## Inputs and Outputs

### Inputs

| Input | Meaning | Notes |
| --- | --- | --- |
| FASTQ/FASTQ.gz | Single- or paired-end sequencing reads | Libraries and mate lists must correspond in order. |
| reference FASTA | Original genome sequence | Uppercase cytosines are considered; masked lowercase cytosines are ignored by upstream. |
| converted indexes | `_f` and `_r` alignment indexes | Build with the same `--aligner` used by the pipeline. |
| BAM | Coordinate-aligned input for standalone filters/calling | Reference FASTA and indexes may also be required. |
| allc TSV/TSV.gz | Per-cytosine methylation calls | Keep files position-sorted for indexing and DMR work. |

### Output Notes

Pipeline outputs can include processed BAM files, mpileup intermediates, allc
tables, allc indexes, trimming/alignment logs, and duplicate metrics. Exact
files depend on `--generate-allc-file`, `--generate-mpileup-file`,
`--compress-output`, `--bgzip`, `--remove-clonal`, and `--keep-temp-files`.

Use a trailing slash for `--path-to-output` and create the directory before
running. Run from a mounted project directory so all durable results remain on
the host.

## Technical Details

Release: [v1.4.7-r1](https://github.com/taffish/methylpy/tree/v1.4.7-r1) · [Package manifest](https://github.com/taffish/methylpy/blob/36a686e8af12fe797aee64841f2e3d4ba08d1922/taffish.toml) · Image: `ghcr.io/taffish/methylpy:1.4.7-r1`

<details>
<summary>Package overview</summary>

`methylpy` packages the methylpy bisulfite-sequencing analysis suite for TAFFISH.

Package identity:

- name: `methylpy`
- command: `taf-methylpy`
- kind: `tool`
- version: `1.4.7-r1`
- TAFFISH app license: Apache-2.0
- upstream: <https://github.com/yupenghe/methylpy>
- official release source: <https://pypi.org/project/methylpy/1.4.7/>

</details>

<details>
<summary>What This App Packages</summary>

The image contains the official methylpy `1.4.7` PyPI source distribution and
the complete local runtime used by its public commands. The GitHub repository's
last tag is `1.2.9`, but the same upstream maintainer released newer versions on
PyPI through `1.4.7`; the TAFFISH package therefore follows the official PyPI
release rather than the stale Git tag series.

The upstream DMR executable is rebuilt from `rms.cpp` for each target
architecture. The image also supplies the alignment, trimming, BAM processing,
duplicate-removal, compression/indexing, and BigWig conversion commands called
by methylpy.

</details>

<details>
<summary>Scope</summary>

This app supports:

- Bowtie 1, Bowtie 2, and minimap2 bisulfite-reference construction
- single-end and paired-end bisulfite or NOMe-seq processing
- trimming, alignment, BAM handling, optional Picard duplicate removal, and
  methylation-state calling
- allc merge, index, filter, binomial testing, annotation, and BigWig export
- DMS/DMR discovery and DMR reidentification
- compressed allc output plus optional bgzip/tabix indexing
- direct Python imports for users of the upstream `methylpy` module API

This app does not include a genome, converted reference index, sequencing data,
or project-specific methylation thresholds. Those inputs remain explicit and
must be supplied by the user.

</details>

<details>
<summary>Container Contents</summary>

- `methylpy`: upstream command with all 13 public subcommands
- `bowtie`, `bowtie-build`: Bowtie 1 alignment backend
- `bowtie2`, `bowtie2-build`: default Bowtie 2 alignment backend
- `minimap2`: long-read-capable alignment backend added in methylpy 1.3
- `cutadapt`: read trimming backend
- `samtools`: BAM manipulation, indexing, FASTA indexing, and mpileup
- `bgzip`, `tabix`: blocked-gzip allc compression and indexing
- `java`, `/picard.jar`: fixed Picard `3.4.0` runtime for duplicate removal
- `wigToBigWig`: TAFFISH compatibility adapter for the exact three-argument
  conversion interface used by methylpy
- Python 3.11 with pinned NumPy, SciPy, pysam, cutadapt, and pyBigWig packages

The compatibility adapter accepts sorted bedGraph, `variableStep` WIG, and
`fixedStep` WIG and writes a standard BigWig through pyBigWig. It intentionally
does not claim the unrelated optional flags of the standalone UCSC utility.

</details>

<details>
<summary>Boundaries</summary>

- The image preserves upstream command behavior; it does not choose references,
  experimental groups, conversion controls, or statistical cutoffs.
- The bundled `wigToBigWig` command implements the interface methylpy calls and
  common sorted WIG/bedGraph input, not every UCSC utility option.
- Picard 3.4.0 requires Java 17. Its pure-Java fallback keeps MarkDuplicates
  usable on arm64 even when x86-specific native code inside the JAR is skipped.
- Methylpy 1.4.7 predates some bundled dependency releases. A documented
  two-line compatibility patch makes dependency-version output tolerant of
  non-UTF-8 compiler metadata and adds the missing return from the native RMS
  helper. No formula, alignment, methylation-calling, or statistical parameter
  is changed. The original sdist and patch are retained under
  `/opt/methylpy/share/`.
- The final image is a runtime, not a Python/Cython extension-development SDK.
  Build tools, pip, wheel caches, generated C/Cython sources, headers, and ELF
  debug symbols are removed after installation; package and bundled-library
  license notices remain available.
- Tiny smoke fixtures verify integration and deterministic file generation;
  they do not establish scientific correctness for a production methylome.

</details>

<details>
<summary>Testing</summary>

Independent, offline smoke tests cover:

- version, imports, top-level help, subcommand discovery, and provenance
- Bowtie 1, Bowtie 2, and minimap2 reference construction
- allc merge/index/filter and bgzip/tabix indexing
- allc-to-BigWig conversion with output read-back
- cutadapt trimming
- Picard duplicate removal through methylpy's Python function
- tiny single- and paired-end Bowtie 2 pipelines through BAM and allc output
- DMR discovery through the native per-architecture RMS executable

The Dockerfile uses a smaller QEMU-safe build-time subset; all runtime smoke
entries are also designed to pass independently in fresh containers.

</details>

## Troubleshooting

- `build-reference` and a pipeline must use the same `--aligner` and matching
  `_f`/`_r` prefixes.
- If Picard exits for lack of memory, pass a smaller value such as
  `--java-options=-Xmx4g` that fits the available container memory.
- If allc chromosomes do not match the FASTA index, review
  `--remove-chr-prefix` and `--add-chr-prefix`.
- If temporary storage fills, move the run to a larger mounted filesystem and
  avoid `--keep-temp-files True` unless debugging.
- Use `taf-methylpy methylpy <subcommand> ...`; a bare
  `taf-methylpy <subcommand> ...` asks command mode to find an executable with
  that subcommand name.

## License and Citation

TAFFISH packaging: `Apache-2.0`.

Upstream license information: Apache-2.0.

TAFFISH app packaging is Apache-2.0. Upstream methylpy is Apache-2.0. Picard is
MIT; dependency notices and exact provenance are retained in the image under
`/opt/methylpy/share/licenses/` and `/opt/methylpy/share/provenance/`. The
packaging patch and checksum are retained under `/opt/methylpy/share/patches/`.

Upstream asks users to cite:

Schultz MD, He Y, Whitaker JW, et al. Human body epigenome maps reveal
noncanonical DNA methylation variation. *Nature*. 2015;523:212-216.
<https://doi.org/10.1038/nature14465> (PMID: 26030523).

### Citing TAFFISH

Han K et al. [TAFFISH: shell-native command-level reproducibility for bioinformatics](https://doi.org/10.1093/bioinformatics/btag825). *Bioinformatics*. 2026;42(12):btag825.
