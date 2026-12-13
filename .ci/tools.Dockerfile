# .ci/tools.Dockerfile - the single tools image every lint/analyse/test
# job runs in (ci-reference section 4): all analysers, the coverage
# toolchain, and the man-page set the 217-test suite exercises.
# manpages-posix/-dev are non-free on Debian (2017a-2, outdated);
# the image stays main-only, so they stay out. Pinned distro; tool versions
# move with the distro, which is the price of a single image and the
# reason baselines exist.
FROM debian:trixie

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential clang cppcheck gcovr shellcheck \
        jq make git ca-certificates curl rsync sudo \
        python3 python3-pip python3-venv \
        man-db manpages manpages-dev \
        iproute2 nftables \
    && rm -rf /var/lib/apt/lists/*

# semgrep and zizmor ship through pip (Debian's set does not carry
# current versions); pre-commit for the shared hook set.
# --ignore-installed: trixie's dpkg typing_extensions has no RECORD,
# pip cannot uninstall it and semgrep needs a newer one; shadowing
# it is fine in a disposable image.
RUN python3 -m pip install --no-cache-dir --break-system-packages \
        --ignore-installed semgrep zizmor pre-commit

# Smoke-check every tool the CI scripts gate on: a missing binary in
# the image fails the build here, not in a lint job three stages later.
RUN gcc --version | head -1 \
    && clang --version | head -1 \
    && cppcheck --version \
    && gcovr --version | head -1 \
    && shellcheck --version | head -2 | tail -1 \
    && semgrep --version \
    && zizmor --version \
    && pre-commit --version \
    && man --version | head -1 \
    && jq --version
