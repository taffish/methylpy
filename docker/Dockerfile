FROM python:3.11-slim-bookworm AS builder

ARG METHYLPY_VERSION=1.4.7
ARG METHYLPY_SDIST_URL=https://files.pythonhosted.org/packages/22/1f/fbcee6e88e48eec5878c042aac0ab9fa10f39e8a8eb1467606e68260a86d/methylpy-1.4.7.tar.gz
ARG METHYLPY_SDIST_SHA256=bbd9ab01cd7b6bba9b96b94aed2e1deee5af405d743eef4f031eb8b846ae8156
ARG NUMPY_VERSION=1.26.4
ARG SCIPY_VERSION=1.13.1
ARG PYSAM_VERSION=0.22.1
ARG CUTADAPT_VERSION=4.9
ARG PYBIGWIG_VERSION=0.3.24
ARG DNAIO_VERSION=1.2.4
ARG XOPEN_VERSION=2.1.0
ARG ISAL_VERSION=1.8.0
ARG ZLIB_NG_VERSION=1.0.0
ARG BACKPORTS_ZSTD_VERSION=1.6.0
ARG SETUPTOOLS_VERSION=75.6.0
ARG WHEEL_VERSION=0.45.1
ARG PICARD_VERSION=3.4.0
ARG PICARD_COMMIT=6c3f23bc2e0d229d75e9f9b04200396bcd067526
ARG PICARD_JAR_SHA256=e76128c283889fc583c9dea33a3b7448974c067d102c9e35be152642d4d5f901
ARG PICARD_LICENSE_SHA256=c9eea75fadb411cd47b06afe1fb5834afbafc350fcb5583d924ac3ea54640ec2

ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN set -eux; \
    for attempt in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=3 update \
       && apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
            binutils \
            build-essential \
            ca-certificates \
            curl \
            libcurl4-openssl-dev \
            libgsl-dev \
            zlib1g-dev; then \
        break; \
      fi; \
      if [ "$attempt" = 5 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 5; \
    done; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/methylpy-build

COPY docker/methylpy-runtime-compat.patch /tmp/methylpy-runtime-compat.patch

RUN set -eux; \
    curl --retry 5 --retry-delay 2 --retry-all-errors \
      --connect-timeout 20 --max-time 1800 -fsSL \
      "${METHYLPY_SDIST_URL}" -o methylpy.tar.gz; \
    curl --retry 5 --retry-delay 2 --retry-all-errors \
      --connect-timeout 20 --max-time 1800 -fsSL \
      "https://github.com/broadinstitute/picard/releases/download/${PICARD_VERSION}/picard.jar" \
      -o picard.jar; \
    curl --retry 5 --retry-delay 2 --retry-all-errors \
      --connect-timeout 20 --max-time 1800 -fsSL \
      "https://raw.githubusercontent.com/broadinstitute/picard/${PICARD_VERSION}/LICENSE.txt" \
      -o picard.LICENSE.txt; \
    echo "${METHYLPY_SDIST_SHA256}  methylpy.tar.gz" | sha256sum -c -; \
    echo "${PICARD_JAR_SHA256}  picard.jar" | sha256sum -c -; \
    echo "${PICARD_LICENSE_SHA256}  picard.LICENSE.txt" | sha256sum -c -; \
    mkdir source; \
    tar --no-same-owner -xzf methylpy.tar.gz -C source --strip-components=1; \
    patch -d source -p1 < /tmp/methylpy-runtime-compat.patch; \
    grep -F 'out.decode("utf-8", errors="replace")' \
      source/methylpy/utilities.py >/dev/null; \
    grep -F 'return 0;' source/methylpy/rms.cpp >/dev/null; \
    python -m venv /opt/methylpy/venv; \
    /opt/methylpy/venv/bin/python -m pip install --no-cache-dir \
      "setuptools==${SETUPTOOLS_VERSION}" \
      "wheel==${WHEEL_VERSION}"; \
    /opt/methylpy/venv/bin/python -m pip install --no-cache-dir \
      "numpy==${NUMPY_VERSION}" \
      "scipy==${SCIPY_VERSION}" \
      "pysam==${PYSAM_VERSION}" \
      "dnaio==${DNAIO_VERSION}" \
      "xopen==${XOPEN_VERSION}" \
      "isal==${ISAL_VERSION}" \
      "zlib-ng==${ZLIB_NG_VERSION}" \
      "backports.zstd==${BACKPORTS_ZSTD_VERSION}" \
      "cutadapt==${CUTADAPT_VERSION}" \
      "pyBigWig==${PYBIGWIG_VERSION}"; \
    /opt/methylpy/venv/bin/python -m pip install --no-cache-dir \
      --no-build-isolation --no-deps ./source; \
    site_dir="$(/opt/methylpy/venv/bin/python -c \
      'import sysconfig; print(sysconfig.get_paths()["purelib"])')"; \
    g++ -O3 -Werror=return-type -o "${site_dir}/methylpy/run_rms_tests.out" \
      "${site_dir}/methylpy/rms.cpp" $(gsl-config --cflags --libs); \
    strip --strip-unneeded "${site_dir}/methylpy/run_rms_tests.out"; \
    mkdir -p \
      /opt/methylpy/bin \
      /opt/methylpy/lib \
      /opt/methylpy/share/doc/methylpy \
      /opt/methylpy/share/licenses/methylpy \
      /opt/methylpy/share/licenses/picard \
      /opt/methylpy/share/patches \
      /opt/methylpy/share/provenance \
      /opt/methylpy/share/source \
      /opt/methylpy/share/testdata; \
    install -m 0644 picard.jar /opt/methylpy/lib/picard.jar; \
    install -m 0644 source/LICENSE.txt \
      /opt/methylpy/share/licenses/methylpy/LICENSE.txt; \
    install -m 0644 picard.LICENSE.txt \
      /opt/methylpy/share/licenses/picard/LICENSE.txt; \
    install -m 0644 source/README.md \
      /opt/methylpy/share/doc/methylpy/README-upstream.md; \
    install -m 0644 source/docs/README.rst \
      /opt/methylpy/share/doc/methylpy/README-upstream.rst; \
    install -m 0644 methylpy.tar.gz \
      "/opt/methylpy/share/source/methylpy-${METHYLPY_VERSION}.tar.gz"; \
    install -m 0644 /tmp/methylpy-runtime-compat.patch \
      /opt/methylpy/share/patches/methylpy-runtime-compat.patch; \
    (cd /opt/methylpy/share/patches \
      && sha256sum methylpy-runtime-compat.patch > SHA256SUMS); \
    rm -rf \
      /opt/methylpy/venv/lib/python3.11/site-packages/wheel \
      /opt/methylpy/venv/lib/python3.11/site-packages/wheel-*.dist-info \
      /opt/methylpy/venv/bin/wheel; \
    /opt/methylpy/venv/bin/python -m pip freeze \
      > /opt/methylpy/share/provenance/python-packages.txt; \
    { \
      printf 'methylpy_version=%s\n' "${METHYLPY_VERSION}"; \
      printf 'methylpy_source=%s\n' "${METHYLPY_SDIST_URL}"; \
      printf 'methylpy_source_sha256=%s\n' "${METHYLPY_SDIST_SHA256}"; \
      printf 'methylpy_upstream_license=Apache-2.0\n'; \
      printf 'picard_version=%s\n' "${PICARD_VERSION}"; \
      printf 'picard_commit=%s\n' "${PICARD_COMMIT}"; \
      printf 'picard_jar_sha256=%s\n' "${PICARD_JAR_SHA256}"; \
      printf 'bigwig_adapter=TAFFISH wigToBigWig-compatible pyBigWig adapter\n'; \
      printf 'compatibility_patch=methylpy-runtime-compat.patch\n'; \
    } > /opt/methylpy/share/provenance/source.txt; \
    rm -rf \
      /opt/methylpy/venv/lib/python3.11/site-packages/pip \
      /opt/methylpy/venv/lib/python3.11/site-packages/pip-*.dist-info \
      /opt/methylpy/venv/bin/pip \
      /opt/methylpy/venv/bin/pip3 \
      /opt/methylpy/venv/bin/pip3.11; \
    find /opt/methylpy/venv -type f -name '*.so*' \
      -exec strip --strip-unneeded '{}' +; \
    find /opt/methylpy/venv/lib/python3.11/site-packages \
      -type d \( -name test -o -name tests \) -prune -exec rm -rf '{}' +; \
    find /opt/methylpy/venv -type f \( \
      -name '*.a' -o -name '*.c' -o -name '*.h' -o -name '*.pxd' \
      -o -name '*.pyc' -o -name '*.pyx' \
    \) -delete; \
    find /opt/methylpy/venv -type d -name '__pycache__' -prune -exec rm -rf '{}' +; \
    chmod -R a+rX /opt/methylpy

FROM python:3.11-slim-bookworm

LABEL org.opencontainers.image.title="methylpy" \
      org.opencontainers.image.description="TAFFISH runtime for methylpy bisulfite-sequencing methylation analysis" \
      org.opencontainers.image.source="https://github.com/yupenghe/methylpy" \
      org.opencontainers.image.licenses="Apache-2.0"

ARG METHYLPY_VERSION=1.4.7
ARG DEBIAN_FRONTEND=noninteractive

ENV TAFFISH_ENV=TAFFISH \
    TAFFISH_NAME=methylpy \
    TAFFISH_VERSION=${METHYLPY_VERSION} \
    TAFFISH_RELEASE=1 \
    PATH=/opt/methylpy/venv/bin:/opt/methylpy/bin:${PATH}

RUN set -eux; \
    for attempt in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=3 update \
       && apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
            bowtie \
            bowtie2 \
            ca-certificates \
            grep \
            gzip \
            libcurl4 \
            libgsl27 \
            minimap2 \
            openjdk-17-jre-headless \
            samtools \
            tabix; then \
        break; \
      fi; \
      if [ "$attempt" = 5 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 5; \
    done; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/* /usr/share/man/*; \
    find /usr/share/doc -type f ! -name copyright -delete; \
    find /usr/share/doc -type l -delete; \
    find /usr/share/doc -depth -type d -empty -delete

COPY --from=builder /opt/methylpy /opt/methylpy
COPY docker/wigToBigWig.py /opt/methylpy/bin/wigToBigWig
COPY docker/methylpy-smoke.sh /opt/methylpy/share/testdata/methylpy-smoke.sh

RUN set -eux; \
    chmod 0755 \
      /opt/methylpy/bin/wigToBigWig \
      /opt/methylpy/share/testdata/methylpy-smoke.sh; \
    mkdir -p /opt/picard; \
    ln -s /opt/methylpy/lib/picard.jar /picard.jar; \
    ln -s /opt/methylpy/lib/picard.jar /opt/picard/picard.jar; \
    { \
      printf 'bowtie=%s\n' "$(dpkg-query -W -f='${Version}' bowtie)"; \
      printf 'bowtie2=%s\n' "$(dpkg-query -W -f='${Version}' bowtie2)"; \
      printf 'minimap2=%s\n' "$(dpkg-query -W -f='${Version}' minimap2)"; \
      printf 'samtools=%s\n' "$(dpkg-query -W -f='${Version}' samtools)"; \
      printf 'tabix=%s\n' "$(dpkg-query -W -f='${Version}' tabix)"; \
      printf 'java=%s\n' "$(dpkg-query -W -f='${Version}' openjdk-17-jre-headless)"; \
      printf 'gsl=%s\n' "$(dpkg-query -W -f='${Version}' libgsl27)"; \
    } > /opt/methylpy/share/provenance/debian-packages.txt; \
    /opt/methylpy/share/testdata/methylpy-smoke.sh identity; \
    /opt/methylpy/share/testdata/methylpy-smoke.sh allc; \
    /opt/methylpy/share/testdata/methylpy-smoke.sh bigwig; \
    wheel_libs="$(find /opt/methylpy/venv/lib/python3.11/site-packages \
      -maxdepth 1 -type d -name '*.libs' -print | paste -sd: -)"; \
    if [ -n "${wheel_libs}" ]; then \
      export LD_LIBRARY_PATH="${wheel_libs}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"; \
    fi; \
    find /opt/methylpy/venv -type f -name '*.so' -print0 \
      | xargs -0 -r ldd > /tmp/methylpy-python-ldd.txt; \
    ldd /opt/methylpy/venv/lib/python3.11/site-packages/methylpy/run_rms_tests.out \
      > /tmp/methylpy-rms-ldd.txt; \
    if grep -F 'not found' /tmp/methylpy-python-ldd.txt /tmp/methylpy-rms-ldd.txt; then \
      exit 1; \
    fi; \
    find /opt/methylpy/venv -type f -name '*.pyc' -delete; \
    find /opt/methylpy/venv -type d -name '__pycache__' -prune -exec rm -rf '{}' +; \
    rm -rf /tmp/taf-methylpy-* /tmp/methylpy-*-ldd.txt /root/.cache

WORKDIR /data
