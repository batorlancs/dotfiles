#!/bin/sh
# Run once with sudo on a Raspberry Pi that is a guard in hosts.toml: always on,
# and what wakes the other computers. Running it again is fine. From the Mac:
#
#   scp ~/.config/barn/guard-setup.sh <user@address>:/tmp/barn-setup.sh
#   ssh -t <user@address> sudo sh /tmp/barn-setup.sh
#
# It starts again by itself when its power comes back, and Raspberry Pi OS has
# the watchdog on, which restarts it when it hangs.
set -eu
user=${SUDO_USER:?run this with sudo}

# It never sleeps, whoever asks.
systemctl mask --quiet sleep.target suspend.target hibernate.target hybrid-sleep.target

# A touch of its power button does not turn it off. Holding it still does.
mkdir -p /etc/systemd/logind.conf.d
cat > /etc/systemd/logind.conf.d/50-barn-guard.conf <<EOT
[Login]
HandlePowerKey=ignore
EOT
systemctl reload systemd-logind

# `barn <name> off` and `restart` work over ssh. barn asks first.
cat > /etc/polkit-1/rules.d/50-barn-power.rules <<EOT
polkit.addRule(function(action, subject) {
    var what = action.id.replace("-multiple-sessions", "");
    if (["org.freedesktop.login1.power-off", "org.freedesktop.login1.reboot"].indexOf(what) >= 0
            && subject.user == "$user") {
        return polkit.Result.YES;
    }
});
EOT
chmod 644 /etc/polkit-1/rules.d/50-barn-power.rules

# Wi-Fi that saves power answers late and can miss packets. 2 is off; it takes
# effect on the next connection, so it is also turned off now where iw is there.
cat > /etc/NetworkManager/conf.d/50-barn-guard.conf <<EOT
[connection-barn-guard]
match-device=type:wifi
wifi.powersave=2
EOT
nmcli general reload conf
if command -v iw > /dev/null; then iw dev wlan0 set power_save off || true; fi

# Its health every 5 minutes, kept for 7 days: the time, the processor's
# temperature, the load, the free memory in MB and what the firmware says of
# power and heat. `barn <name> status` shows the last day of it.
cat > /usr/local/lib/barn-health <<'EOT'
#!/bin/sh
set -eu
log=/var/lib/barn-health/log
heat=$(awk '{printf "%.1f", $1 / 1000}' /sys/class/thermal/thermal_zone0/temp)
load=$(cut -d' ' -f1 /proc/loadavg)
free=$(awk '/^MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)
bits=$(vcgencmd get_throttled 2> /dev/null | cut -d= -f2)
echo "$(date +%s) $heat $load $free ${bits:--}" >> "$log"
if [ "$(wc -l < "$log")" -gt 2300 ]; then
  tail -n 2016 "$log" > "$log.new"
  mv "$log.new" "$log"
fi
EOT
chmod 755 /usr/local/lib/barn-health
cat > /etc/systemd/system/barn-health.service <<EOT
[Unit]
Description=Write down the temperature, load and power for barn

[Service]
Type=oneshot
User=$user
StateDirectory=barn-health
ExecStart=/usr/local/lib/barn-health
EOT
cat > /etc/systemd/system/barn-health.timer <<EOT
[Unit]
Description=barn-health every 5 minutes

[Timer]
OnBootSec=1min
OnUnitActiveSec=5min

[Install]
WantedBy=timers.target
EOT
systemctl daemon-reload
systemctl enable --quiet --now barn-health.timer
systemctl start barn-health.service
echo "done"
