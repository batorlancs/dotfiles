#!/bin/sh
# Run once with sudo on a Linux computer with NetworkManager, so that `barn`
# can put it to sleep, turn it off and restart it over ssh, wake it over Wi-Fi
# and reach it with its lid closed. Running it again is fine. From the Mac:
#
#   scp ~/.config/barn/linux-setup.sh <user@address>:/tmp/barn-setup.sh
#   barn <name> run "sudo sh /tmp/barn-setup.sh"
set -eu
user=${SUDO_USER:?run this with sudo}

# logind asks for a password when the one suspending, turning off or
# restarting is not at the screen.
cat > /etc/polkit-1/rules.d/50-barn-power.rules <<EOF
polkit.addRule(function(action, subject) {
    var what = action.id.replace("-multiple-sessions", "");
    if (["org.freedesktop.login1.suspend", "org.freedesktop.login1.power-off",
         "org.freedesktop.login1.reboot"].indexOf(what) >= 0 && subject.user == "$user") {
        return polkit.Result.YES;
    }
});
EOF
chmod 644 /etc/polkit-1/rules.d/50-barn-power.rules
# The file's names from before: barn was called fleet, and at first it covered
# only sleep. The other two files below had fleet in their names too.
rm -f /etc/polkit-1/rules.d/50-fleet-power.rules /etc/polkit-1/rules.d/50-fleet-suspend.rules

# A closed lid does not put a laptop to sleep while it is plugged in. On battery
# it still does, so that it does not run hot in a bag.
mkdir -p /etc/systemd/logind.conf.d
cat > /etc/systemd/logind.conf.d/50-barn-lid.conf <<EOF
[Login]
HandleLidSwitchExternalPower=ignore
EOF
rm -f /etc/systemd/logind.conf.d/50-fleet-lid.conf
systemctl reload systemd-logind

# 8 is "magic": Wi-Fi stays connected in sleep and a magic packet wakes it.
cat > /etc/NetworkManager/conf.d/50-barn-wake.conf <<EOF
[connection-barn-wake]
match-device=type:wifi
wifi.wake-on-wlan=8
EOF
rm -f /etc/NetworkManager/conf.d/50-fleet-wake.conf
nmcli general reload conf

# It takes effect on the next connection, so connect again once ssh has ended.
wifi=$(nmcli -t -f UUID,TYPE connection show --active | sed -n 's/:802-11-wireless$//p' | head -1)
[ -z "$wifi" ] || systemd-run --quiet --collect sh -c "sleep 2; nmcli connection up $wifi"
echo "done; Wi-Fi reconnects in a moment"
