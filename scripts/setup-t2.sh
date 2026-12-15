#!/usr/bin/env bash
# ==============================================================================
# Script maestro Tarea 2 (OpenLDAP + ProFTPD + FTPES + nftables + verificación)
# Ejecuta en una sola orden:
#   1. Copia de seguridad de /etc/proftpd y /etc/ldap
#   2. Instalación y carga de OpenLDAP (t2_01_setup_ldap.sh)
#   3. Instalación y configuración base de ProFTPD (t2_02_setup_proftpd.sh)
#   4. Certificado SAN (CA RA3), FTPES y nftables (t2_03_certificado_ftpes.sh)
#   5. Verificación integral (t2_04_verificar_todo.sh)
#
# Uso:
#   sudo ./scripts/setup-t2.sh              # Todo en la misma máquina
#   sudo ./scripts/setup-t2.sh --solo ldap  # Solo parte LDAP (máquina ldap)
#   sudo ./scripts/setup-t2.sh --solo ftp   # Solo parte FTP (máquina ftp)
# ==============================================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Este script debe ejecutarse con sudo o como root." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="/root/backup-t2-$(date +%F_%H%M%S)"
SOLO="todo"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --solo)
            SOLO="${2:-}"
            shift 2
            ;;
        -h|--help)
            sed -n '2,16p' "$0"
            exit 0
            ;;
        *)
            echo "[ERROR] Opción desconocida: $1" >&2
            exit 1
            ;;
    esac
done

echo "=== [1/5] Creando copia de seguridad en $BACKUP_DIR ==="
mkdir -p "$BACKUP_DIR"
cp -a /etc/proftpd "$BACKUP_DIR/proftpd" 2>/dev/null || true
cp -a /etc/ldap "$BACKUP_DIR/ldap" 2>/dev/null || true

if [[ "$SOLO" == "todo" || "$SOLO" == "ldap" ]]; then
    echo "=== [2/5] Desplegando OpenLDAP (dc=asir,dc=lan) ==="
    bash "${SCRIPT_DIR}/t2_01_setup_ldap.sh"
fi

if [[ "$SOLO" == "todo" || "$SOLO" == "ftp" ]]; then
    echo "=== [3/5] Desplegando ProFTPD base, permisos, anónimo, cuotas y mod_ban ==="
    bash "${SCRIPT_DIR}/t2_02_setup_proftpd.sh"

    echo "=== [4/5] Configurando FTPES (CA RA3) y nftables ==="
    bash "${SCRIPT_DIR}/t2_03_certificado_ftpes.sh"

    echo "=== [5/5] Verificación integral ==="
    ss -tulpn | grep -E ':21|:389|:50000' || true
    bash "${SCRIPT_DIR}/t2_04_verificar_todo.sh" || true
fi

echo ""
echo "[OK] Tarea 2 (modo: $SOLO) completada. Backup en $BACKUP_DIR."
