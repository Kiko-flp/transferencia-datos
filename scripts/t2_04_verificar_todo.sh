#!/usr/bin/env bash
# ==============================================================================
# T2: Script de verificación integral (ejecutar en ftp o cliente según prueba)
# ==============================================================================

set -euo pipefail

FTP_HOST="${FTP_HOST:-ftp.asir.lan}"
LDAP_HOST="${LDAP_HOST:-ldap.asir.lan}"
PASS_USER="${PASS_USER:-Asir2026!}"

echo "=== 1. Comprobación LDAP desde ftp/cliente ==="
ldapsearch -x -H "ldap://${LDAP_HOST}" -b "dc=asir,dc=lan" "(objectClass=posixAccount)" uid gidNumber | head -n 25 || true

echo ""
echo "=== 2. Usuario virtual inexistente en /etc/passwd local ==="
if getent passwd alumno1 >/dev/null 2>&1; then
    echo "[AVISO] alumno1 aparece en NSS local"
else
    echo "[OK] getent passwd alumno1 vacío (usuario puramente virtual LDAP)"
fi

echo ""
echo "=== 3. Sintaxis y estado de ProFTPD ==="
if command -v proftpd >/dev/null 2>&1; then
    proftpd -t || true
    systemctl is-active proftpd || true
fi

echo ""
echo "=== 4. Acceso anónimo (lectura pub, 550 en pub, subida incoming, ls incoming denegado) ==="
curl -s --ftp-ssl-control -k "ftp://${FTP_HOST}/bienvenida.txt" || true
echo ""
echo "Subida a pub/ (esperado error 550):"
echo "prueba" | curl -s -T - --ftp-ssl-control -k "ftp://${FTP_HOST}/no_permitido.txt" || echo "[OK] Rechazado con código FTP de denegación"
echo "Subida a incoming/ (esperado éxito):"
echo "buzon" | curl -s -T - --ftp-ssl-control -k "ftp://${FTP_HOST}/incoming/test_$(date +%s).txt" && echo "[OK] Subida a incoming correcta"

echo ""
echo "=== 5. Prueba FTPES (TLS 1.2/1.3) y cálculo pasivo ==="
curl -v --ssl-reqd -k -u "profe1:${PASS_USER}" "ftp://${FTP_HOST}/comun/" 2>&1 | grep -E "220|AUTH TLS|234|TLSv1|227|229|226" || true

echo ""
echo "[OK] Verificación finalizada."
