# A new machine for `mise run test:docker`: a distro as its installer leaves
# it, a user who can sudo, and this checkout in ~/setup/rcfiles, where run.sh
# would have cloned it. Nothing of the setup itself is in the image: the
# container runs it (tests/docker/check.sh), from the start, every time.
# Only the downloaded fonts are kept from one run to the next.

ARG BASE=ubuntu:26.04

# The checkout as it is now, as a git clone: uncommitted and new files
# included, ignored ones left out (.gitignore; Dockerfile.dockerignore keeps
# this machine's .git and local state out of the build).
FROM alpine:3 AS checkout
RUN apk add --no-cache git
COPY . /work
RUN git -C /work init -q -b master \
    && git -C /work add -A \
    && git -C /work -c user.name=rcfiles -c user.email=rcfiles@localhost \
        commit -q -m "The checkout under test" \
    && git clone -q /work /checkout \
    && git -C /checkout remote remove origin

FROM ${BASE}
# What an installed system has and its container image leaves out.
RUN if command -v apt-get >/dev/null; then \
        apt-get update && apt-get install -y --no-install-recommends sudo python3; \
    else \
        dnf install -y sudo python3; \
    fi
ENV LANG=C.UTF-8
RUN useradd --create-home --shell /bin/bash tester \
    && echo 'tester ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/tester
USER tester
# The fonts are kept between runs, in a volume (compose.yaml): made here, the
# directory it's mounted on is the user's.
RUN mkdir -p /home/tester/.local/share/fonts
COPY --from=checkout --chown=tester:tester /checkout /home/tester/setup/rcfiles
WORKDIR /home/tester/setup/rcfiles
CMD ["tests/docker/check.sh"]
