#!/usr/bin/env bash
# ==============================================================================
# Script maestro Tarea 1 (rclone + Google Drive + Dropbox + systemd)
# Ejecuta en una sola orden:
#   1. Copia de seguridad de systemd/rclone.conf
#   2. Instalación y guía de rclone (t1_01_instalar_rclone.sh)
#   3. Batería de pruebas P2-P5 si gdrive: y dropbox: existen (t1_02_pruebas_rclone.sh)
#   4. Instalación del temporizador systemd diario (t1_03_automatizar_systemd.sh)
#
# Uso:
#   sudo ./scripts/setup-t1.sh
# ==============================================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Este script debe ejecutarse con sudo o como root." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${RCLONE_USER:-${SUDO_USER:-root}}"
BACKUP_DIR="/root/backup-t1-$(date +%F_%H%M%S)"
SIMULAR_FLAG=""
if [[ "${1:-}" == "--simular-dropbox" ]]; then
    SIMULAR_FLAG="--simular-dropbox"
fi

echo "=== [1/4] Creando copia de seguridad en $BACKUP_DIR ==="
mkdir -p "$BACKUP_DIR"
cp -a /etc/systemd/system/rclone-sync.* "$BACKUP_DIR/" 2>/dev/null || true

echo "=== [2/4] Instalando rclone ==="
if [[ "$TARGET_USER" == "root" ]]; then
    bash "${SCRIPT_DIR}/t1_01_instalar_rclone.sh" $SIMULAR_FLAG
else
    su - "$TARGET_USER" -c "bash '${SCRIPT_DIR}/t1_01_instalar_rclone.sh' $SIMULAR_FLAG"
fi

echo "=== [3/4] Ejecutando pruebas P2-P5 (si remotos configurados) ==="
if rclone listremotes 2>/dev/null | grep -q '^gdrive:$' && \
   ( [[ -n "$SIMULAR_FLAG" ]] || rclone listremotes 2>/dev/null | grep -q '^dropbox:$' ); then
    if [[ "$TARGET_USER" == "root" ]]; then
        bash "${SCRIPT_DIR}/t1_02_pruebas_rclone.sh" $SIMULAR_FLAG
    else
        su - "$TARGET_USER" -c "bash '${SCRIPT_DIR}/t1_02_pruebas_rclone.sh' $SIMULAR_FLAG"
    fi
else
    echo "[AVISO] Remotos 'gdrive:' y/o 'dropbox:' aún no configurados."
    echo "        Ejecuta 'rclone config' como '$TARGET_USER' y después:"
    echo "        bash ${SCRIPT_DIR}/t1_02_pruebas_rclone.sh"
fi

echo "=== [4/4] Configurando temporizador systemd diario ==="
bash "${SCRIPT_DIR}/t1_03_automatizar_systemd.sh"

echo ""
echo "[OK] Tarea 1 completada. Backup en $BACKUP_DIR."
