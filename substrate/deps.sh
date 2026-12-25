#!/usr/bin/env bash
# Copyright IBM Corp. 2012, 2025
# SPDX-License-Identifier: MIT


# This file contains version information for all dependencies
# required by the Vagrant substrates. Substrates are built
# and cached based on the git commit id. This allows substrates
# to be reused until a new version requires an updated substrate
# to be created. Some substrates (like windows) are built using
# a package manager and have more updates applied outside our
# view. Update the date below to force a new substrate build
# when no libraries need to be updated:

# curl (.tar.gz) - https://curl.se/download.html
curl_version="8.24.0"
curl_shasum="879678355aba249bff88332d297dae28c606dbd435720faa52d166c2abf15ef4"

# libarchive (.tar.gz) - https://github.com/libarchive/libarchive/releases
libarchive_version="3.8.12"
libarchive_shasum="6f7a14d9988277aa115ef9b6c83a4aaae8e0ff0aa5861ed1e743dbd81f4d7454"

# libffi (.tar.gz) - https://github.com/libffi/libffi/releases
libffi_version="3.4.7"
libffi_shasum="138607dee268bdecf374adf9144c00e839e38541f75f24a1fcf18b78fda48b2d"

# libgcrypt (.tar.bz2) - https://gnupg.org/download/index.html
libgcrypt_version="1.12.5"
libgcrypt_shasum="e44f3071bd66b6b06b7982af42bef28001984f7ea240f9fa74b575202686cbdd"

# libgpg-error (.tar.bz2) - https://gnupg.org/download/index.html
libgpg_error_version="1.62"
libgpg_error_shasum="d83366a8b18ed79fcd8225bf5711bf7091edde40728b6a490b8ad0a7c012efd7"

# libgmp (.tar.bz2) - https://gmplib.org/download/gmp/
libgmp_version="6.3.0"
libgmp_shasum="ac28211a7cfb609bae2e2c8d6058d66c8fe96434f740cf6fe2e47b000d1c20cb"

# libiconv (.tar.gz) - https://ftp.gnu.org/pub/gnu/libiconv/
libiconv_version="1.18"
libiconv_shasum="3b08f5f4f9b4eb82f151a7040bfd6fe6c6fb922efe4b1659c66ea933276965e8"

# libidn2 (.tar.gz) - https://ftp.gnu.org/gnu/libidn/
libidn2_version="2.3.8"
libidn2_shasum="f557911bf6171621e1f72ff35f5b1825bb35b52ed45325dcdee931e5d3c0787a"

# libpsl (.tar.gz) - https://github.com/rockdaboot/libpsl/releases
libpsl_version="0.21.5"
libpsl_shasum="1dcc9ceae8b128f3c0b3f654decd0e1e891afc6ff81098f227ef260449dae208"

# libssh2 (.tar.gz) - https://libssh2.org/download/
libssh2_version="1.11.1"
libssh2_shasum="d9ec76cbe34db98eec3539fe2c899d26b0c837cb3eb466a56b0f109cabf658f7"

# libunistring (.tar.gz) - https://ftp.gnu.org/gnu/libunistring/
libunistring_version="1.3"
libunistring_shasum="8ea8ccf86c09dd801c8cac19878e804e54f707cf69884371130d20bde68386b7"

# libxml2 (.tar.xz) - https://download.gnome.org/sources/libxml2/2.12/
libxml2_version="2.15.4"
libxml2_shasum="98087fd181d9070724f3fbc65c7377db03038eb92bd882374daff44940138821"

# libxslt (.tar.xz) - https://download.gnome.org/sources/libxslt/1.1/
libxslt_version="1.1.45"
libxslt_shasum="9acfe68419c4d06a45c550321b3212762d92f41465062ca4ea19e632ee5d216e"

# libyaml (.tar.gz) - https://github.com/yaml/libyaml/releases
libyaml_version="0.2.7"
libyaml_shasum="0c39256b8be0fc689f5c7bfdea1bc9f3fb1fd648468fd3cc6fd375e09ffb6f13"

# openssl (.tar.gz) - https://openssl-library.org/source/
openssl_version="3.5.10"
openssl_shasum="809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03"

# readline (.tar.gz) - https://ftp.gnu.org/gnu/readline/
readline_version="8.3"
readline_shasum="fe5383204467828cd495ee8d1d3c037a7eba1389c22bc6a041f627976f9061cc"

# ruby (.zip) - https://cache.ruby-lang.org/pub/ruby/
ruby_version="4.0.10"
ruby_shasum="aaa2003c2dcb2bc18cbc8616c953884c6ccc551d6965d2e27bc6cf826ca3f9e0"

# xz (.tar.gz) - https://tukaani.org/xz/#_stable
xz_version="5.8.5"
xz_shasum="7393bd41ebac79c9817547f27b599a55db5574978f5902453f5a9e6665fec789"

# zlib (.tar.gz) - https://zlib.net/
zlib_version="1.4"
zlib_shasum="02dd159783677a749c04adbdd02b55b8a2bcc7e054f51b76b549199a916ad584"

# libxcrypt (.tar.xz) - https://github.com/besser82/libxcrypt/releases
libxcrypt_version="4.4.38"
libxcrypt_shasum="80304b9c306ea799327f01d9a7549bdb28317789182631f1b54f4511b4206dd6"

# cacert (.pem) - https://curl.se/docs/sslcerts.html
cacert_version="2026-12-03"
cacert_shasum="e356a5219f234da64b8589947e3a6f1ed9fc0906358c8d354d804bf3c0ff2f12"

# Only used for macOS
# NOTE: The 10.12 SDK was the earliest version of the
#       SDK which could properly build all the dependencies
# NOTE: Old SDK does not appear to work on arm, disable for now
#macos_sdk_file="MacOSX10.12.sdk.tgz"
#macos_deployment_target="10.12"
# The earliest version the package is tested on. Also in package/support/darwin/distribution.xml.
macos_deployment_target="15.0"
