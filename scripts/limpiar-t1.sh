#!/usr/bin/env bash
# ==============================================================================
# Limpieza completa de la Tarea 1 (rclone + systemd + carpetas de prueba)
# Uso:
#   sudo ./scripts/limpiar-t1.sh              # Limpia systemd, logs, pruebas y dropbox simulado
#   sudo ./scripts/limpiar-t1.sh --todo       # Además borra rclone.conf y el binario /usr/bin/rclone
# ==============================================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Este script debe ejecutarse con sudo o como root." >&2
    exit 1
fi

BORRAR_TODO=0
if [[ "${1:-}" == "--todo" ]]; then
    BORRAR_TODO=1
fi

TARGET_USER="${RCLONE_USER:-${SUDO_USER:-root}}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

echo "=== [1/4] Deteniendo y eliminando temporizador/servicio systemd ==="
systemctl disable --now rclone-sync.timer 2>/dev/null || true
systemctl stop rclone-sync.service 2>/dev/null || true
rm -f /etc/systemd/system/rclone-sync.service /etc/systemd/system/rclone-sync.timer
systemctl daemon-reload

echo "=== [2/4] Eliminando logs y carpetas temporales de pruebas ==="
rm -rf /var/log/rclone
rm -rf /root/ra4-rclone-pruebas /root/dropbox-simulado
if [[ -n "$TARGET_HOME" && "$TARGET_HOME" != "/root" ]]; then
    rm -rf "${TARGET_HOME}/ra4-rclone-pruebas" "${TARGET_HOME}/dropbox-simulado"
fi

if [[ "$BORRAR_TODO" -eq 1 ]]; then
    echo "=== [3/4] Eliminando configuración rclone.conf y binario rclone ==="
    rm -rf /root/.config/rclone
    if [[ -n "$TARGET_HOME" && "$TARGET_HOME" != "/root" ]]; then
        rm -rf "${TARGET_HOME}/.config/rclone"
    fi
    rm -f /usr/bin/rclone /usr/local/bin/rclone
    rm -f /usr/share/man/man1/rclone.1
else
    echo "=== [3/4] Conservando rclone.conf y binario rclone (usa --todo para borrarlos) ==="
fi

echo "=== [4/4] Limpiando backups antiguos de T1 si procede ==="
echo "[INFO] Backups en /root/backup-t1-* conservados por seguridad."
echo "[OK] Limpieza de Tarea 1 completada."
