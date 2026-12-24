# Builds the vagrant-rogue .rpm, with its own Ruby. From the repository root:
#
#   docker build -f rpm.Dockerfile --output dist .
#
# That builds for this machine's processor. Name another with --platform, linux/amd64 or
# linux/arm64; it works through emulation, but takes far longer than on its own hardware.
#
# The package needs at least the glibc of the substrate stage's AlmaLinux: 9's 2.34, which
# covers RHEL and its rebuilds from 9 onwards, and current Fedora.

FROM --platform=$BUILDPLATFORM golang:1.25 AS launcher
ARG TARGETARCH
WORKDIR /src
COPY . .
RUN CGO_ENABLED=0 make "bin/launcher/linux-$(echo "${TARGETARCH}" | sed s/amd64/x86_64/)"

# Ruby, OpenSSL, curl and the libraries they need, in /opt/vagrant
FROM almalinux:9 AS substrate
RUN dnf install -yq --allowerasing --setopt=install_weak_deps=False \
    autoconf automake bzip2 ca-certificates curl diffutils file findutils gcc gcc-c++ libtool \
    make patch perl pkgconf-pkg-config python3 unzip which xz zip
WORKDIR /src
COPY substrate substrate
COPY --from=launcher /src/bin bin
RUN MAKEFLAGS="-j$(nproc)" ./substrate/run.sh /out

FROM substrate AS install
ARG ROGUE_TAG=v2.4.9-ng2.1
ARG ROGUE_VERSION=2.4.9.ng2.1
ARG ROGUE_SHA256=4b439dbad2cec1a002cc36ea48b254deda583f911ce43a8eb934684f26332860
# for a gem that is not released yet, name another place to get it from
ARG ROGUE_URL=https://github.com/darkn3rd/rogue/releases/download/${ROGUE_TAG}/vagrant-${ROGUE_VERSION}.gem
COPY package package
RUN curl -fsSL -o /vagrant.gem "${ROGUE_URL}" \
  && echo "${ROGUE_SHA256}  /vagrant.gem" | sha256sum -c \
  && ./package/install-vagrant /out/substrate_linux_*.zip /vagrant.gem /installed

FROM --platform=$BUILDPLATFORM ruby:3.4 AS package
ARG TARGETARCH
ARG ROGUE_VERSION=2.4.9.ng2.1
RUN apt-get update && apt-get install -yq --no-install-recommends rpm unzip \
  && gem install --no-document fpm
WORKDIR /src
COPY package package
COPY --from=install /installed/vagrant-installed.zip /vagrant-installed.zip
# build-rpm reads the architecture from the file name
RUN zip="/installed_linux_$(echo "${TARGETARCH}" | sed s/amd64/x86_64/).zip" \
  && mv /vagrant-installed.zip "${zip}" \
  && ./package/build-rpm "${zip}" /pkgs "${ROGUE_VERSION}"

FROM scratch
COPY --from=package /pkgs /
