Security fixes for libssh2 1.11.1, whose fixes are not in a release yet. They are from the Debian
package 1.11.1-6 (<https://sources.debian.org/src/libssh2/1.11.1-6/debian/patches/>), unchanged,
and under libssh2's own license. `substrate/run.sh` applies them in the order in `series`. Remove
them once a newer libssh2 has the fixes.
