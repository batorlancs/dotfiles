#!/bin/sh
# Lets the security chip (TPM2) unlock an encrypted Omarchy disk at startup, so
# that a restart needs nobody at the keyboard. The disk password keeps working
# and is asked for whenever the chip refuses. Whoever has the whole computer
# gets past the encryption with this; the disk alone stays unreadable.
#
#   scp ~/.config/barn/linux-tpm-unlock.sh <user@address>:/tmp/barn-tpm.sh
#   barn <name> run "sudo sh /tmp/barn-tpm.sh"          (asks the disk password)
#   barn <name> run "sudo sh /tmp/barn-tpm.sh --undo"
#
# How: a small initramfs hook, barn-tpm, runs just before the `encrypt` hook
# and opens the disk with cryptsetup's own TPM2 token. `encrypt` does nothing
# when the disk is open already, and asks for the password when it is not.
set -eu
die() { echo "barn-tpm: $*" >&2; exit 1; }

hook=/etc/initcpio/hooks/barn-tpm
install=/etc/initcpio/install/barn-tpm
conf=/etc/mkinitcpio.conf.d/zz-barn-tpm.conf
# The same three from when barn was called fleet: removed, so that only one
# hook opens the disk.
old="/etc/initcpio/hooks/fleet-tpm /etc/initcpio/install/fleet-tpm /etc/mkinitcpio.conf.d/zz-fleet-tpm.conf"

[ "$(id -u)" = 0 ] || die "run this with sudo"
[ ! -e /var/lib/pacman/db.lck ] || die "an update is running; try again when it is done"
spec=$(tr ' ' '\n' < /proc/cmdline | sed -n 's/^cryptdevice=//p' | head -1)
case $spec in
PARTUUID=*) disk=$(readlink -f "/dev/disk/by-partuuid/$(echo "${spec#PARTUUID=}" | cut -d: -f1)") ;;
*) die "no cryptdevice=PARTUUID=... on the kernel command line" ;;
esac
[ -b "$disk" ] || die "the encrypted disk was not found"

if [ "${1:-}" = --undo ]; then
    rm -f "$hook" "$install" "$conf" $old
    omarchy-boot-rebuild
    systemd-cryptenroll --wipe-slot=tpm2 "$disk"
    echo "undone: the disk password is asked at every start again"
    exit 0
fi
[ $# = 0 ] || die "the only option is --undo"

[ -e "/usr/lib/modules/$(uname -r)/vmlinuz" ] || die "restart first, the kernel was updated"
[ -e /dev/tpmrm0 ] || die "there is no TPM2 chip"
cryptsetup isLuks --type luks2 "$disk" || die "$disk is not LUKS2"

echo "1/4 the chip gets its own key to $disk (type the DISK password)"
systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 "$disk"

echo "2/4 the startup hook"
mkdir -p /etc/initcpio/hooks /etc/initcpio/install
rm -f $old
cat > "$install" <<'EOF'
#!/bin/bash
build() {
    local lib
    map add_module 'tpm_tis?' 'tpm_crb?'
    add_binary timeout
    add_binary /usr/lib/cryptsetup/libcryptsetup-token-systemd-tpm2.so
    # Loaded only when used, so mkinitcpio does not find these by itself.
    for lib in /usr/lib/libtss2-{esys,mu,rc,tcti-device}.so.0 /usr/lib/libcrypto.so.[34]; do
        [[ -e $lib ]] && add_binary "$lib"
    done
    add_runscript
}
help() {
    echo "Opens the encrypted root with the TPM2 chip, before the encrypt hook."
}
EOF
cat > "$hook" <<'EOF'
#!/usr/bin/ash
run_hook() {
    local dev name rest resolved i=0
    [ -n "$cryptdevice" ] || return 0
    IFS=: read -r dev name rest <<EOC
$cryptdevice
EOC
    modprobe -a -q dm-crypt >/dev/null 2>&1
    while [ ! -e /dev/tpmrm0 ] && [ "$i" -lt 30 ]; do sleep 0.1; i=$((i + 1)); done
    [ -e /dev/tpmrm0 ] || return 0
    resolved=$(resolve_device "$dev") || return 0
    timeout 20 cryptsetup open --type luks2 --token-only "$resolved" "$name" </dev/null >/dev/null 2>&1 ||
        echo "The security chip did not unlock the disk."
    return 0
}
EOF
cat > "$conf" <<'EOF'
# barn-tpm goes right before encrypt, whatever Omarchy's own list is.
if [[ " ${HOOKS[*]} " == *" encrypt "* && " ${HOOKS[*]} " != *" barn-tpm "* ]]; then
  _barn=" ${HOOKS[*]} "
  read -ra HOOKS <<<"${_barn/ encrypt / barn-tpm encrypt }"
  unset _barn
fi
EOF

echo "3/4 a trial image, to see the chip unlock the disk from inside it"
trial=$(mktemp -d /var/tmp/barn-tpm.XXXXXX)
if /usr/bin/mkinitcpio -k "$(uname -r)" -g "$trial/image" >"$trial/log" 2>&1 &&
    mkdir "$trial/root" && (cd "$trial/root" && lsinitcpio -x ../image) &&
    [ -e "$trial/root/hooks/barn-tpm" ] &&
    unshare -m sh -c '
        for d in dev sys proc run; do mkdir -p "$1/$d"; mount --rbind "/$d" "$1/$d"; done
        chroot "$1" /usr/bin/timeout 20 /usr/bin/cryptsetup open --test-passphrase \
            --type luks2 --token-only "$2" </dev/null' sh "$trial/root" "$disk"; then
    rm -rf --one-file-system "$trial"
else
    rm -f "$hook" "$install" "$conf"
    systemd-cryptenroll --wipe-slot=tpm2 "$disk" || true
    die "the trial failed, so nothing at startup was changed; see $trial/log"
fi
echo "    it does"

echo "4/4 the real startup files"
omarchy-boot-rebuild || die "rebuilding failed: do NOT restart yet; --undo tries to put it back"
echo "done: the next restart should not ask for the disk password"
