# rogue-installers

This is an unofficial fork of [hashicorp/vagrant-installers](https://github.com/hashicorp/vagrant-installers).
It builds the Linux packages of [darkn3rd/rogue](https://github.com/darkn3rd/rogue), with Ruby 4.0
included, and needs only Docker:

```bash
docker build -f deb.Dockerfile --output dist .
docker build -f rpm.Dockerfile --output dist .
```

Add `--platform linux/arm64` or `--platform linux/amd64` to build for another processor. Through
emulation that can take over an hour.

The packages are named `vagrant-rogue`. They need Ubuntu 22.04, Debian 12, Fedora, or
AlmaLinux, Rocky Linux or RHEL 9, or newer. The macOS, Windows, AppImage and Arch builds have not
been updated for Ruby 4.0, and the GitHub workflows here only work at HashiCorp.

The rest of this file is the original README.

# Vagrant Installer Generators

This project is able to build installers for Vagrant. The installers
contain the full-stack of Vagrant dependencies: Ruby, RubyGems, Vagrant,
etc.

**Current status:** Production quality. This project has generated the
installers and packages in use by Vagrant on Linux, Windows, and macOS
since March, 2012.

## How it Works

1. **Substrate Layer** - This contains all the pre-compiled software
  for the various platforms that Vagrant has installers for. These are
  generated whenever dependencies change and are built/distributed by
  HashiCorp. 

2. **Package Layer** - This is a set of scripts that can install a
  specific version of Vagrant into a substrate and package it up for
  the running operating system. 

## Prerequisites

The Vagrant Installer Generators use GitHub workflows to generate 
both the substrate layer and the package layer. Due to requirements
of the building and packaging process, local builds are no longer
supported.

