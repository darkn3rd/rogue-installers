# Builds the vagrant-rogue .deb, with its own Ruby. From the repository root:
#
#   docker build -f deb.Dockerfile --output dist .
#
# That builds for this machine's processor. Name another with --platform, linux/amd64 or
# linux/arm64; it works through emulation, but takes far longer than on its own hardware.
#
# The package needs at least the glibc of the substrate stage's Ubuntu: 22.04's 2.35, which
# covers Ubuntu 22.04 and Debian 12 onwards.

FROM --platform=$BUILDPLATFORM golang:1.25 AS launcher
ARG TARGETARCH
WORKDIR /src
COPY . .
RUN CGO_ENABLED=0 make "bin/launcher/linux-$(echo "${TARGETARCH}" | sed s/amd64/x86_64/)"

# Ruby, OpenSSL, curl and the libraries they need, in /opt/vagrant
FROM ubuntu:22.04 AS substrate
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -yq --no-install-recommends \
    autoconf automake build-essential ca-certificates chrpath curl libtool perl pkg-config \
    python3 unzip zip
WORKDIR /src
COPY substrate substrate
COPY --from=launcher /src/bin bin
RUN MAKEFLAGS="-j$(nproc)" ./substrate/run.sh /out

FROM --platform=$BUILDPLATFORM ruby:3.4 AS gem
# v2.4.9-ng2.1. For source that is not released yet, name another commit
ARG ROGUE_COMMIT=be0a8a7e42e509f8299d0d9bb8983a99e712e365
ARG ROGUE_VERSION=2.4.9.ng2.1
ARG ROGUE_REPO=https://github.com/darkn3rd/rogue.git
COPY package/build-gem /build-gem
RUN ROGUE_REPO="${ROGUE_REPO}" bash /build-gem "${ROGUE_COMMIT}" "${ROGUE_VERSION}" /vagrant.gem

FROM substrate AS install
COPY package package
COPY --from=gem /vagrant.gem /vagrant.gem
RUN ./package/install-vagrant /out/substrate_ubuntu_*.zip /vagrant.gem /installed

FROM --platform=$BUILDPLATFORM ruby:3.4 AS package
ARG TARGETARCH
ARG ROGUE_VERSION=2.4.9.ng2.1
RUN apt-get update && apt-get install -yq --no-install-recommends unzip \
  && gem install --no-document fpm
WORKDIR /src
COPY package package
COPY --from=install /installed/vagrant-installed.zip /vagrant-installed.zip
# build-deb reads the architecture from the file name
RUN zip="/installed_ubuntu_$(echo "${TARGETARCH}" | sed s/amd64/x86_64/).zip" \
  && mv /vagrant-installed.zip "${zip}" \
  && ./package/build-deb "${zip}" /pkgs "${ROGUE_VERSION}"

FROM scratch
COPY --from=package /pkgs /
