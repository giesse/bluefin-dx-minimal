#!/usr/bin/env bash
# Build the *same* upstream xkeyboard-config release as the pinned base,
# instead of downgrading a Fedora 45 base to a Fedora 44 RPM.
set -euo pipefail
trap 'echo "build-gabvorak failed at line $LINENO" >&2' ERR
echo 'a94ce28a498db341313dbb4eb4c87121e394a79d82b746636fc82848bfd783a6  /input/gabvorak.patch' | sha256sum -c
mkdir -p /tmp/src /tmp/check /tmp/rpmbuild/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS} /out
version=$(rpm -q --qf '%{VERSION}' xkeyboard-config)
release=$(rpm -q --qf '%{RELEASE}' xkeyboard-config)
src_name=$(rpm -q --qf '%{SOURCERPM}' xkeyboard-config)
test "$src_name" = "xkeyboard-config-$version-$release.src.rpm"
printf '%s-%s\n' "$version" "$release" > /out/base-xkb.txt
dnf5 -y install rpm-build rpmdevtools dnf-plugins-core patch diffutils python3
dnf5 download --source --destdir=/tmp/src "xkeyboard-config-$version-$release"
src="/tmp/src/$src_name"
test -f "$src"
fedora=$(rpm -E '%{fedora}')
arch=$(rpm -E '%{_arch}')
key="/usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-$fedora-$arch"
[[ -f "$key" ]] || key="/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-$fedora-$arch"
test -f "$key"
rpmkeys --import "$key"
rpmkeys --checksig --verbose "$src" | tee /tmp/signature.log
grep -Eiq 'Signature.*: OK' /tmp/signature.log
test "$(rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}' "$src")" = "xkeyboard-config-$version-$release"
rpm -i --define '_topdir /tmp/rpmbuild' "$src"
spec=/tmp/rpmbuild/SPECS/xkeyboard-config.spec
dnf5 builddep -y "$spec"
# Refuse to guess how upstream applies its patches. Verify and adapt as needed.
grep -Eq '^%autosetup([[:space:]]|$)' "$spec"
! grep -Eq '^%autosetup.*[[:space:]]-N([[:space:]]|$)' "$spec"
! grep -Eq '^Patch999:' "$spec"
test "$(grep -c '^BuildArch:' "$spec")" = 1
test "$(grep -c '^Release:' "$spec")" = 1
sed -i '/^BuildArch:/i Patch999: gabvorak-xkeyboard-config.patch' "$spec"
sed -i '/^Release:/s/$/.gabvorak1/' "$spec"
cp /input/gabvorak.patch /tmp/rpmbuild/SOURCES/gabvorak-xkeyboard-config.patch
source0=$(rpmspec -P "$spec" | awk '/^Source(0)?:[[:space:]]*/ {print $2}')
archive="/tmp/rpmbuild/SOURCES/${source0##*/}"
printf "Source0: %s\n" "$archive"
[[ -f "$archive" ]] || { ls -l /tmp/rpmbuild/SOURCES; exit 1; }
tar -xf "$archive" -C /tmp/check --strip-components=1
(cd /tmp/check && patch --dry-run --batch --fuzz=0 -p1 -i /input/gabvorak.patch)
rpmbuild -bb --define '_topdir /tmp/rpmbuild' "$spec"
rpm="/tmp/rpmbuild/RPMS/noarch/xkeyboard-config-$version-$release.gabvorak1.noarch.rpm"
test "$(rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}' "$rpm")" = "xkeyboard-config-$version-$release.gabvorak1.noarch"
cp "$rpm" /out/gabvorak.rpm
