#!/usr/bin/env bash
# ==============================================================================
# Limpieza y reversión completa de la Tarea 2 (OpenLDAP + ProFTPD + FTPES + nftables)
# Uso:
#   sudo ./scripts/limpiar-t2.sh              # Limpia todo (LDAP + FTP)
#   sudo ./scripts/limpiar-t2.sh --solo ldap  # Solo limpia OpenLDAP
#   sudo ./scripts/limpiar-t2.sh --solo ftp   # Solo limpia ProFTPD, certificados y nftables
#   sudo ./scripts/limpiar-t2.sh --purgar     # Además desinstala paquetes slapd y proftpd-*
# ==============================================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Este script debe ejecutarse con sudo o como root." >&2
    exit 1
fi

SOLO="todo"
PURGAR=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --solo)
            SOLO="${2:-}"
            shift 2
            ;;
        --purgar)
            PURGAR=1
            shift
            ;;
        -h|--help)
            sed -n '2,10p' "$0"
            exit 0
            ;;
        *)
            echo "[ERROR] Opción desconocida: $1" >&2
            exit 1
            ;;
    esac
done

if [[ "$SOLO" == "todo" || "$SOLO" == "ftp" ]]; then
    echo "=== [FTP 1/4] Deteniendo ProFTPD y limpiando configuración ==="
    systemctl stop proftpd 2>/dev/null || true
    rm -f /etc/proftpd/conf.d/{10-base,20-ldap,30-permisos,40-anonimo,50-limites-cuotas,60-tls}.conf
    rm -f /etc/proftpd/ftpquota.limittab /etc/proftpd/ftpquota.tallytab
    rm -rf /var/log/proftpd /var/run/proftpd

    echo "=== [FTP 2/4] Eliminando estructura /srv/ftp y certificados ==="
    rm -rf /srv/ftp/usuarios /srv/ftp/comun /srv/ftp/entregas /srv/ftp/pub
    rm -rf /etc/ssl/proftpd /etc/ssl/ca-ra3

    echo "=== [FTP 3/4] Limpiando reglas nftables ==="
    if command -v nft >/dev/null 2>&1; then
        nft flush ruleset || true
    fi

    if [[ "$PURGAR" -eq 1 ]]; then
        echo "=== [FTP 4/4] Purgando paquetes proftpd-* ==="
        DEBIAN_FRONTEND=noninteractive apt-get purge -y -qq proftpd-core proftpd-mod-ldap proftpd-mod-crypto || true
        apt-get autoremove -y -qq || true
    fi
fi

if [[ "$SOLO" == "todo" || "$SOLO" == "ldap" ]]; then
    echo "=== [LDAP 1/2] Deteniendo slapd ==="
    systemctl stop slapd 2>/dev/null || true

    if [[ "$PURGAR" -eq 1 ]]; then
        echo "=== [LDAP 2/2] Purgando slapd y base de datos ==="
        DEBIAN_FRONTEND=noninteractive apt-get purge -y -qq slapd ldap-utils || true
        rm -rf /etc/ldap/slapd.d /var/lib/ldap
        apt-get autoremove -y -qq || true
    else
        echo "=== [LDAP 2/2] Conservando paquete slapd (usa --purgar para borrarlo) ==="
    fi
fi

# Restaurar copia de seguridad previa si existe
LATEST_BACKUP="$(ls -dt /root/backup-t2-* 2>/dev/null | head -n 1 || true)"
if [[ -n "$LATEST_BACKUP" && "$PURGAR" -eq 0 ]]; then
    echo "[INFO] Backup previo disponible en: $LATEST_BACKUP"
fi

echo "[OK] Limpieza de Tarea 2 (modo: $SOLO) completada."
