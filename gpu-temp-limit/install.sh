#!/usr/bin/env bash
# sudo bash install.sh            install and start
# sudo bash install.sh remove     stop and remove everything
set -e; cd "$(dirname "$0")"; [ "$(id -u)" = 0 ] || { echo "Run it with sudo."; exit 1; }
if [ "$1" = remove ]; then systemctl disable --now gpu-temp-limit || true; rm -f /usr/local/sbin/gpu-temp-limit /etc/systemd/system/gpu-temp-limit.service /etc/default/gpu-temp-limit; systemctl daemon-reload; echo removed; exit; fi
install -o root -g root -m 755 gpu-temp-limit /usr/local/sbin/gpu-temp-limit
install -o root -g root -m 644 gpu-temp-limit.service /etc/systemd/system/gpu-temp-limit.service
[ -f /etc/default/gpu-temp-limit ] || printf 'GPU_MAX=80\nBOARD_MAX=90\n' > /etc/default/gpu-temp-limit
systemctl daemon-reload; systemctl enable gpu-temp-limit; systemctl restart gpu-temp-limit; sleep 4; systemctl status gpu-temp-limit --no-pager | head -14
