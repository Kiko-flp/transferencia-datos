#!/usr/bin/env bash
# ==============================================================================
# T2 - P2, P3, P4, P5: Instalación y configuración base de ProFTPD + LDAP +
# estructura de directorios, anónimo, cuotas (100 MB) y límites/mod_ban.
# Ejecutar en la máquina: ftp (como root / sudo)
# ==============================================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Ejecuta este script con sudo." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== [1/6] Instalando paquetes ProFTPD y utilidades ==="
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq proftpd-core proftpd-mod-ldap proftpd-mod-crypto ldap-utils nftables

echo "=== [2/6] Creando estructura /srv/ftp (usuarios, comun, entregas, pub/incoming) ==="
mkdir -p /srv/ftp/usuarios /srv/ftp/comun /srv/ftp/entregas /srv/ftp/pub/incoming
mkdir -p /var/log/proftpd /var/run/proftpd
echo "d /run/proftpd 0755 root root -" > /etc/tmpfiles.d/proftpd-ban.conf
systemd-tmpfiles --create /etc/tmpfiles.d/proftpd-ban.conf

# Permisos Unix coherentes con los GIDs de LDAP (5001 ftpprofes, 5002 ftpalumnos)
chmod 755 /srv/ftp /srv/ftp/usuarios
chown root:5001 /srv/ftp/comun
chmod 775 /srv/ftp/comun
chown root:5001 /srv/ftp/entregas
# Sticky + escritura de grupo/otros controlada por ProFTPD (<Limit>);
# si varios grupos escriben, 1773 (o ACL para 5001 y 5002) evita borrado ajeno.
chmod 1773 /srv/ftp/entregas

# Acceso anónimo: pub solo lectura, incoming solo subida
chown root:nogroup /srv/ftp/pub
chmod 755 /srv/ftp/pub
echo "Archivo público de lectura en el servidor FTP ASIR-RA4." > /srv/ftp/pub/bienvenida.txt
chmod 644 /srv/ftp/pub/bienvenida.txt
chown ftp:nogroup /srv/ftp/pub/incoming
chmod 733 /srv/ftp/pub/incoming

echo "=== [3/6] Habilitando módulos en /etc/proftpd/modules.conf ==="
MOD_CONF="/etc/proftpd/modules.conf"
if [[ -f "$MOD_CONF" ]]; then
    sed -i 's/^#\s*LoadModule mod_ldap.c/LoadModule mod_ldap.c/' "$MOD_CONF"
    sed -i 's/^#\s*LoadModule mod_tls.c/LoadModule mod_tls.c/' "$MOD_CONF"
    sed -i 's/^#\s*LoadModule mod_quotatab.c/LoadModule mod_quotatab.c/' "$MOD_CONF"
    sed -i 's/^#\s*LoadModule mod_quotatab_file.c/LoadModule mod_quotatab_file.c/' "$MOD_CONF"
    sed -i 's/^#\s*LoadModule mod_ban.c/LoadModule mod_ban.c/' "$MOD_CONF"
fi

echo "=== [4/6] Inicializando tablas de cuotas (100 MB duros para ftpalumnos) ==="
LIMITTAB="/etc/proftpd/ftpquota.limittab"
TALLYTAB="/etc/proftpd/ftpquota.tallytab"
rm -f "$LIMITTAB" "$TALLYTAB"
ftpquota --create-table --type=limit --table-path="$LIMITTAB"
ftpquota --create-table --type=tally --table-path="$TALLYTAB"
# Cuota dura (hard) de 100 MiB (bytes-in-avail = 104857600) para el grupo ftpalumnos
ftpquota --add-record --type=limit --table-path="$LIMITTAB" \
    --name=ftpalumnos --quota-type=group --limit-type=hard \
    --bytes-upload=104857600

echo "=== [5/6] Copiando configuraciones a /etc/proftpd/conf.d/ (sin TLS aún) ==="
cp "$REPO_DIR/config/proftpd/conf.d/10-base.conf" /etc/proftpd/conf.d/
cp "$REPO_DIR/config/proftpd/conf.d/20-ldap.conf" /etc/proftpd/conf.d/
cp "$REPO_DIR/config/proftpd/conf.d/30-permisos.conf" /etc/proftpd/conf.d/
cp "$REPO_DIR/config/proftpd/conf.d/40-anonimo.conf" /etc/proftpd/conf.d/
cp "$REPO_DIR/config/proftpd/conf.d/50-limites-cuotas.conf" /etc/proftpd/conf.d/
# Nota: 60-tls.conf se activa tras generar el certificado en t2_03_certificado_ftpes.sh
#       para poder capturar primero una sesión FTP en plano con Wireshark (P6.3).

# Desactivar QuotaEngine off por defecto en proftpd.conf para que prevalezca 50-limites-cuotas.conf
sed -i 's/^QuotaEngine off/#QuotaEngine off/' /etc/proftpd/proftpd.conf

echo "=== [6/6] Validando sintaxis y reiniciando ProFTPD ==="
proftpd -t
systemctl restart proftpd
systemctl status proftpd --no-pager -l
