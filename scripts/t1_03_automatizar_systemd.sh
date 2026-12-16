#!/usr/bin/env bash
# ==============================================================================
# T1 - P6: Instalación y activación del temporizador systemd para rclone copy
# Ejecutar en la máquina: cliente (como root / sudo)
# ==============================================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Ejecuta este script con sudo." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

TARGET_USER="${RCLONE_USER:-${SUDO_USER:-root}}"

echo "=== [1/4] Preparando directorio de logs ==="
mkdir -p /var/log/rclone
chown -R "${TARGET_USER}:${TARGET_USER}" /var/log/rclone

echo "=== [2/4] Copiando unidades systemd (User=${TARGET_USER}) ==="
if [[ -f "$REPO_DIR/config/systemd/rclone-sync.service" && -f "$REPO_DIR/config/systemd/rclone-sync.timer" ]]; then
    cp "$REPO_DIR/config/systemd/rclone-sync.service" /etc/systemd/system/rclone-sync.service
    cp "$REPO_DIR/config/systemd/rclone-sync.timer" /etc/systemd/system/rclone-sync.timer
else
    cat > /etc/systemd/system/rclone-sync.service <<EOF
[Unit]
Description=Copia diaria de rclone (gdrive:ASIR-RA4 -> dropbox:ASIR-RA4)
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
User=${TARGET_USER}
Environment=RCLONE_CONFIG_PASS=***
ExecStart=/usr/bin/rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4 --log-file=/var/log/rclone/rclone-copy.log --log-level INFO
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
    cat > /etc/systemd/system/rclone-sync.timer <<'EOF'
[Unit]
Description=Temporizador diario para rclone copy (ASIR-RA4)

[Timer]
OnCalendar=daily
Persistent=true
RandomizedDelaySec=120

[Install]
WantedBy=timers.target
EOF
fi
sed -i "s/^User=.*/User=${TARGET_USER}/" /etc/systemd/system/rclone-sync.service

echo "[IMPORTANTE] Edita /etc/systemd/system/rclone-sync.service para:"
echo "  - Ajustar User= a tu usuario local"
echo "  - Configurar RCLONE_CONFIG_PASS con tu contraseña real de rclone.conf"
echo "    (o usar EnvironmentFile=/etc/rclone/rclone.env con permisos 600)."

echo "=== [3/4] Recargando systemd y habilitando timer ==="
systemctl daemon-reload
systemctl enable --now rclone-sync.timer

echo "=== [4/4] Estado del timer ==="
systemctl list-timers --all | grep rclone-sync || true
