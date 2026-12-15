#!/usr/bin/env bash
# ==============================================================================
# T2 - P1: Instalación y carga de slapd con base dc=asir,dc=lan
# Ejecutar en la máquina: ldap (como root / sudo)
# Variables configurables:
#   LDAP_DOMAIN="asir.lan"
#   LDAP_ADMIN_PASS="..."
#   USER_DEFAULT_PASS="..."
# ==============================================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Ejecuta este script con sudo." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

LDAP_DOMAIN="${LDAP_DOMAIN:-asir.lan}"
LDAP_BASE="${LDAP_BASE:-dc=asir,dc=lan}"
LDAP_ADMIN_PASS="${LDAP_ADMIN_PASS:-AdminAsir2026}"
USER_DEFAULT_PASS="${USER_DEFAULT_PASS:-Asir2026!}"

echo "=== [1/4] Preconfigurando e instalando slapd y ldap-utils ==="
export DEBIAN_FRONTEND=noninteractive
debconf-set-selections <<EOF
slapd slapd/internal/generated_adminpw password ${LDAP_ADMIN_PASS}
slapd slapd/internal/adminpw password ${LDAP_ADMIN_PASS}
slapd slapd/password2 password ${LDAP_ADMIN_PASS}
slapd slapd/password1 password ${LDAP_ADMIN_PASS}
slapd slapd/domain string ${LDAP_DOMAIN}
slapd shared/organization string ASIR
slapd slapd/backend select MDB
slapd slapd/purge_database boolean true
slapd slapd/move_old_database boolean true
slapd slapd/no_configuration boolean false
EOF

apt-get update -qq
apt-get install -y -qq slapd ldap-utils

echo "=== [2/4] Generando LDIF con contraseñas SSHA reales ==="
SSHA_HASH="$(slappasswd -h '{SSHA}' -s "${USER_DEFAULT_PASS}")"
TMP_LDIF="$(mktemp)"
sed "s|{SSHA}\*\*\*|${SSHA_HASH}|g" "$REPO_DIR/config/ldap/base.ldif" > "$TMP_LDIF"

echo "=== [3/4] Cargando OUs, grupos (ftpprofes/ftpalumnos) y usuarios ==="
ldapadd -x -D "cn=admin,${LDAP_BASE}" -w "${LDAP_ADMIN_PASS}" -c -f "$TMP_LDIF" || true
rm -f "$TMP_LDIF"

echo "=== [4/4] Verificación local de entradas LDAP ==="
ldapsearch -x -H ldap://127.0.0.1 -b "${LDAP_BASE}" "(objectClass=posixAccount)" uid uidNumber gidNumber homeDirectory loginShell
echo "[OK] Directorio LDAP listo. Desde la máquina ftp prueba:"
echo "     ldapsearch -x -H ldap://ldap.asir.lan -b ${LDAP_BASE}"
