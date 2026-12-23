# Private draft only; pin is the verified upstream 45.20261222 AMD64 manifest.
ARG BASE=ghcr.io/ublue-os/bluefin-dx@sha256:73e57603fc365cac5d239e938780bd4a980d3e4e6616056218be109b387f3b8d
FROM ${BASE} AS gabvorak
COPY gabvorak.patch build-gabvorak.sh /input/
RUN bash /input/build-gabvorak.sh

FROM ${BASE}
COPY --from=gabvorak /out/gabvorak.rpm /tmp/gabvorak.rpm
COPY --from=gabvorak /out/base-xkb.txt /tmp/base-xkb.txt
RUN set -eux; \
    rpm -q --qf '%{VERSION}-%{RELEASE}\n' xkeyboard-config | diff - /tmp/base-xkb.txt; \
    rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}.%{ARCH}\n' | sort > /tmp/packages.before; \
    dnf5 -y --setopt=localpkg_gpgcheck=0 install /tmp/gabvorak.rpm; \
    dnf5 -y --setopt=install_weak_deps=False install git-daemon; \
    rpm -q git-daemon xkeyboard-config; \
    test "$(rpm -q --qf '%{VERSION}-%{RELEASE}' xkeyboard-config)" = "$(cat /tmp/base-xkb.txt).gabvorak1"; \
    if rpm -q chatgpt; then echo 'Unexpected ChatGPT package'; exit 1; fi; \
    xkb=/usr/share/xkeyboard-config-2; \
    test -d "$xkb" || xkb=/usr/share/X11/xkb; \
    grep -qi gabvorak "$xkb/rules/base.xml"; \
    grep -q 'xkb_symbols "gabvorak"' "$xkb/symbols/us"; \
    grep -q 'xkb_symbols "gabvorak"' "$xkb/symbols/it"; \
    rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}.%{ARCH}\n' | sort > /tmp/packages.after; \
    echo 'Package delta (review build log before using):'; \
    diff -u /tmp/packages.before /tmp/packages.after || test "$?" = 1; \
    comm -23 /tmp/packages.before /tmp/packages.after | grep -v "^xkeyboard-config " > /tmp/changed-existing || test "$?" = 1; \
    test ! -s /tmp/changed-existing; \
    comm -13 /tmp/packages.before /tmp/packages.after | grep -v -E "^(git-daemon|xkeyboard-config) " > /tmp/extra-packages || test "$?" = 1; \
    test ! -s /tmp/extra-packages; \
    test "$(systemctl --root=/ is-enabled git.socket || true)" = disabled; \
    test "$(systemctl --root=/ is-enabled git@.service || true)" = static; \
    printf 'd /var/lib/git 0755 root root - -\n' > /usr/lib/tmpfiles.d/bluefin-minimal-git.conf; \
    dnf5 clean all; \
    rm -rf /run/dnf /var/cache/libdnf5 /var/lib/dnf/repos; \
    rm -f /var/log/dnf5.log /var/cache/ldconfig/aux-cache; \
    rm -f /tmp/gabvorak.rpm /tmp/base-xkb.txt /tmp/packages.before /tmp/packages.after /tmp/changed-existing /tmp/extra-packages; \
    bootc container lint

# Trust only this image repository after rebasing; preserve all upstream policy entries.
COPY trust/cosign.pub /usr/lib/pki/containers/giesse-bluefin-dx-minimal.pub
COPY trust/registry.yaml /etc/containers/registries.d/giesse-bluefin-dx-minimal.yaml
COPY trust/configure-image-trust.py /tmp/configure-image-trust.py
RUN python3 /tmp/configure-image-trust.py && rm /tmp/configure-image-trust.py && bootc container lint
