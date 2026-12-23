# Bluefin DX minimal

An AMD64 derivative of Universal Blue Bluefin DX, intended to keep custom
OS changes limited to two packages: git-daemon and xkeyboard-config with
English/Italian Gabvorak. ChatGPT is intentionally **not** bundled. User
applications are installed and updated independently.

The xkeyboard-config RPM is rebuilt from the exact signed Fedora source
RPM corresponding to the chosen upstream image, not downgraded. The build
fails if the source package or patch does not match, if any other existing
package changes, or if git.socket is enabled. The service remains disabled
until the owner explicitly configures it. See LICENSE.xkeyboard-config for
upstream copyright and permission notices; the upstream package retains
them. No additional license for the Gabvorak contribution is asserted here.

Build on Fedora/Bluefin with Podman. The default BASE is the tested
Bluefin DX 45.20261222 AMD64 digest; the scheduled workflow resolves and
verifies the latest stable digest using Universal Blue's published keys.
The workflow builds, checks the package delta and lint, signs the candidate
and promotes only a verified digest to stable. The custom signed-image
trust policy applies only to ghcr.io/giesse/bluefin-dx-minimal.

This is an experimental personal image, not an official Universal Blue
product. Do not rebase before verifying the image signature, current
deployment fallback, and physical hardware compatibility. No destructive
migration or automatic restart is provided.
