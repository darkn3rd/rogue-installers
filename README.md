# rogue-installers

This is an unofficial fork of [hashicorp/vagrant-installers](https://github.com/hashicorp/vagrant-installers).
It builds the Linux, macOS and Windows packages of [darkn3rd/rogue](https://github.com/darkn3rd/rogue),
with Ruby 4.0 included.

## Linux

This needs only Docker:

```bash
docker build -f deb.Dockerfile --output dist .
docker build -f rpm.Dockerfile --output dist .
```

Add `--platform linux/arm64` or `--platform linux/amd64` to build for another processor. Through
emulation that can take over an hour.

The packages are named `vagrant-rogue`. They need Ubuntu 22.04, Debian 12, Fedora, or
AlmaLinux, Rocky Linux or RHEL 9, or newer.

## Windows

The [Windows workflow](.github/workflows/windows.yml) builds the MSI on GitHub, then tests it on
Windows Server 2022 and 2025. The MSI is an artifact of each run, named after its version. It is for
64-bit Windows, is not signed, and does not install next to HashiCorp's Vagrant.

MSI versions are only numbers, so `2.4.9.ng2.1` shows as `2.4.9.21` in the installed programs.

## macOS

The [macOS workflow](.github/workflows/macos.yml) builds one package for Apple Silicon and Intel on
GitHub, then tests it on macOS 15 and 26. The package is an artifact of each run, named `pkg`. It needs
macOS 15 or newer.

It is not signed, so macOS does not open it if it was downloaded with a browser. Either allow it in
System Settings > Privacy & Security, or install it in a terminal:

```bash
sudo installer -pkg vagrant-rogue_2.4.9.ng2.1_darwin_universal.pkg -target /
```

It does not install next to HashiCorp's Vagrant, or on Intel next to Homebrew's `vagrant-rogue`. To
remove it, run `sudo /opt/vagrant/uninstall-vagrant-rogue`.

## Other systems

The AppImage and Arch builds have not been updated for Ruby 4.0.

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

