## Установка

```bash
cp monitoring.sh /usr/local/bin/monitoring.sh
chmod +x /usr/local/bin/monitoring.sh

useradd -r -s /usr/sbin/nologin monitoring

touch /var/log/monitoring.log
mkdir -p /var/lib/monitoring
chown monitoring:monitoring /var/log/monitoring.log
chown -R monitoring:monitoring /var/lib/monitoring

cp systemd/monitoring.service /etc/systemd/system/monitoring.service
cp systemd/monitoring.timer   /etc/systemd/system/monitoring.timer
systemctl daemon-reload
systemctl enable --now monitoring.timer
