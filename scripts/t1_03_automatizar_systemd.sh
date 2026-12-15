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

echo "=== [1/4] Preparando directorio de logs ==="
mkdir -p /var/log/rclone
chown -R "${SUDO_USER:-2asird}:${SUDO_USER:-2asird}" /var/log/rclone

echo "=== [2/4] Copiando unidades systemd ==="
cp "$REPO_DIR/config/systemd/rclone-sync.service" /etc/systemd/system/rclone-sync.service
cp "$REPO_DIR/config/systemd/rclone-sync.timer" /etc/systemd/system/rclone-sync.timer

echo "[IMPORTANTE] Edita /etc/systemd/system/rclone-sync.service para:"
echo "  - Ajustar User= a tu usuario local"
echo "  - Configurar RCLONE_CONFIG_PASS con tu contraseña real de rclone.conf"
echo "    (o usar EnvironmentFile=/etc/rclone/rclone.env con permisos 600)."

echo "=== [3/4] Recargando systemd y habilitando timer ==="
systemctl daemon-reload
systemctl enable --now rclone-sync.timer

echo "=== [4/4] Estado del timer ==="
systemctl list-timers --all | grep rclone-sync || true
