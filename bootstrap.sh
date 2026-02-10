#!/usr/bin/env bash
set -e

ROLE="$1"
if [[ "$ROLE" != "master" && "$ROLE" != "backup" ]]; then
  echo "Usage: sudo ./bootstrap.sh [master|backup]"
  exit 1
fi

echo "==> Bootstrapping as $ROLE"

# Load config
set -a
source ./config.env
set +a

# Validate required vars
for v in INTERFACE VIP NETMASK VRRP_ID VRRP_PASSWORD; do
  [[ -z "${!v}" ]] && echo "Missing $v" && exit 1
done

# Base packages
apt update -y
apt install -y nginx keepalived curl ufw prometheus-node-exporter gettext

# ---------- NGINX ----------
cp nginx/nginx.conf /etc/nginx/nginx.conf
cp nginx/site.conf /etc/nginx/conf.d/default.conf
mkdir -p /var/www/html
cp app/index.html /var/www/html/index.html

systemctl enable nginx
systemctl restart nginx

# ---------- KEEPALIVED ----------
useradd --system --no-create-home --shell /usr/sbin/nologin keepalived_script || true

cp keepalived/check_nginx.sh /etc/keepalived/check_nginx.sh
chmod +x /etc/keepalived/check_nginx.sh

if [[ "$ROLE" == "master" ]]; then
  export STATE=MASTER
  export PRIORITY=$MASTER_PRIORITY
else
  export STATE=BACKUP
  export PRIORITY=$BACKUP_PRIORITY
fi

envsubst < keepalived/keepalived.conf.tpl > /etc/keepalived/keepalived.conf

# Validate before start
keepalived -t

systemctl enable keepalived
systemctl restart keepalived

# ---------- FIREWALL ----------
ufw allow 22
ufw allow 80
ufw allow 112
ufw allow 9100

# ---------- PROMETHEUS + GRAFANA (MASTER ONLY) ----------
if [[ "$ROLE" == "master" ]]; then
  apt install -y prometheus

  envsubst < prometheus/prometheus.yml.tpl > /etc/prometheus/prometheus.yml
  systemctl restart prometheus

  apt install -y apt-transport-https software-properties-common
  add-apt-repository -y "deb https://packages.grafana.com/oss/deb stable main"
  apt update -y
  apt install -y grafana
  systemctl enable grafana-server
  systemctl start grafana-server

  ufw allow ${PROMETHEUS_PORT}
  ufw allow ${GRAFANA_PORT}
fi

ufw --force enable

echo "==> DONE: $ROLE node ready"
