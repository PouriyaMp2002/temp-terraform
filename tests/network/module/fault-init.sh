#!/bin/bash
set -eu
mkdir -p /opt/network-test
printf 'network-lab-ok\n' > /opt/network-test/index.html
cat > /etc/systemd/system/network-test-http.service <<'EOF'
[Unit]
Description=Disposable HTTP test target
After=network-online.target
[Service]
User=nobody
ExecStart=/usr/bin/python3 -m http.server 8080 --bind 0.0.0.0 --directory /opt/network-test
Restart=always
[Install]
WantedBy=multi-user.target
EOF
cat > /usr/local/bin/network-egress-probe <<'EOF'
#!/bin/bash
if result=$(curl -4fsS --connect-timeout 4 --max-time 8 https://checkip.amazonaws.com 2>/dev/null); then
  printf '%s OK %s\n' "$(date -u +%FT%TZ)" "$result"
else
  printf '%s FAIL internet egress\n' "$(date -u +%FT%TZ)"
fi
EOF
chmod 0755 /usr/local/bin/network-egress-probe
cat > /etc/systemd/system/network-egress-probe.service <<'EOF'
[Unit]
Description=Record internet connectivity during route faults
[Service]
Type=oneshot
ExecStart=/usr/local/bin/network-egress-probe
StandardOutput=append:/var/log/network-egress-probe.log
EOF
cat > /etc/systemd/system/network-egress-probe.timer <<'EOF'
[Unit]
Description=Periodic lab egress test
[Timer]
OnBootSec=15s
OnUnitActiveSec=20s
[Install]
WantedBy=timers.target
EOF
systemctl daemon-reload
systemctl enable --now network-test-http.service network-egress-probe.timer
