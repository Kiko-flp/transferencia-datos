#!/usr/bin/env bash
# ==============================================================================
# T2 - P6 & P7: Certificado SAN para ftp.asir.lan firmado por la CA del RA3,
# activación de FTPES (60-tls.conf) y carga de nftables (PassivePorts 50000-50100).
# Ejecutar en la máquina: ftp (como root / sudo)
#
# Variables configurables si ya tienes la CA del RA3 en disco:
#   CA_CERT="/ruta/a/ca-ra3.crt"
#   CA_KEY="/ruta/a/ca-ra3.key"
# Si no existen, se genera una CA local de ejemplo para pruebas en /etc/ssl/ca-ra3.
# ==============================================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Ejecuta este script con sudo." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

CA_DIR="/etc/ssl/ca-ra3"
CA_CERT="${CA_CERT:-$CA_DIR/ca-ra3.crt}"
CA_KEY="${CA_KEY:-$CA_DIR/ca-ra3.key}"
FTP_SSL_DIR="/etc/ssl/proftpd"

mkdir -p "$CA_DIR" "$FTP_SSL_DIR"

echo "=== [1/4] Comprobando CA del RA3 ==="
if [[ ! -f "$CA_CERT" || ! -f "$CA_KEY" ]]; then
    echo "[AVISO] No se encontró CA_CERT/CA_KEY en $CA_CERT. Generando CA de respaldo RA3..."
    openssl genrsa -out "$CA_KEY" 4096
    openssl req -x509 -new -nodes -key "$CA_KEY" -sha256 -days 3650 \
        -subj "/C=ES/ST=Madrid/L=Madrid/O=ASIR-RA3/CN=CA-ASIR-RA3" \
        -out "$CA_CERT"
fi
cp "$CA_CERT" "$FTP_SSL_DIR/ca-ra3.crt"

echo "=== [2/4] Generando clave y CSR con SAN para ftp.asir.lan ==="
SAN_EXT="$(mktemp)"
cat > "$SAN_EXT" <<'EOF'
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = @alt_names

[alt_names]
DNS.1 = ftp.asir.lan
DNS.2 = ftp
EOF

openssl genrsa -out "$FTP_SSL_DIR/ftp.asir.lan.key" 2048
openssl req -new -key "$FTP_SSL_DIR/ftp.asir.lan.key" \
    -subj "/C=ES/ST=Madrid/L=Madrid/O=ASIR-RA4/CN=ftp.asir.lan" \
    -out "$FTP_SSL_DIR/ftp.asir.lan.csr"

openssl x509 -req -in "$FTP_SSL_DIR/ftp.asir.lan.csr" \
    -CA "$FTP_SSL_DIR/ca-ra3.crt" -CAkey "$CA_KEY" -CAcreateserial \
    -out "$FTP_SSL_DIR/ftp.asir.lan.crt" -days 397 -sha256 -extfile "$SAN_EXT"

rm -f "$SAN_EXT" "$FTP_SSL_DIR/ftp.asir.lan.csr"
chmod 600 "$FTP_SSL_DIR/ftp.asir.lan.key"
chmod 644 "$FTP_SSL_DIR/ftp.asir.lan.crt" "$FTP_SSL_DIR/ca-ra3.crt"

echo "=== [3/4] Activando FTPES (60-tls.conf) y validando ProFTPD ==="
cp "$REPO_DIR/config/proftpd/conf.d/60-tls.conf" /etc/proftpd/conf.d/60-tls.conf
proftpd -t
systemctl restart proftpd

echo "=== [4/4] Aplicando cortafuegos nftables (puerto 21 + 50000-50100) ==="
cp "$REPO_DIR/config/nftables/ftp-server.nft" /etc/nftables.conf
systemctl enable --now nftables
nft -f /etc/nftables.conf
nft list ruleset | head -n 30
echo "[OK] FTPES y nftables activos en ftp.asir.lan."
