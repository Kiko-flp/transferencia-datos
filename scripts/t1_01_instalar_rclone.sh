#!/usr/bin/env bash
# ==============================================================================
# T1 - P1: Instalación de rclone, guía de configuración de remotos (gdrive,
# dropbox) y protección con contraseña de rclone.conf.
# Ejecutar en la máquina: cliente (con salida a Internet / adaptador NAT)
# ==============================================================================

set -euo pipefail

echo "=== [1/4] Instalando rclone (paquete oficial) ==="
if ! command -v rclone >/dev/null 2>&1; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq curl unzip
    curl -fsSL https://rclone.org/install.sh | sudo bash
else
    echo "[INFO] rclone ya está instalado."
fi

echo ""
echo "=== [2/4] Versión instalada ==="
rclone version

echo ""
echo "=== [3/4] Instrucciones interactivas de configuración ==="
cat <<'EOF'
Ejecuta ahora `rclone config` para crear:
  1. Remoto `gdrive`:
     - n) New remote -> name: gdrive
     - Storage: drive (Google Drive)
     - scope: 1 (Full access all files / alcance drive)
     - Si trabajas sin entorno gráfico, en otro equipo con navegador ejecuta:
         rclone authorize "drive"
       y pega el token JSON resultante.
  2. Remoto `dropbox`:
     - n) New remote -> name: dropbox
     - Storage: dropbox
     - Si no tienes escritorio: `rclone authorize "dropbox"`
  3. Proteger la configuración con contraseña:
     - En el menú principal de `rclone config`, pulsa:
       s) Set configuration password -> a) Add Password
EOF

echo ""
echo "=== [4/4] Verificación de cifrado de rclone.conf y remotos ==="
CONF_FILE="$(rclone config file | tail -n 1)"
echo "Fichero de configuración: $CONF_FILE"
if [[ -f "$CONF_FILE" ]]; then
    echo "Primeras líneas de $CONF_FILE (debe mostrar RCLONE_ENCRYPT_V0):"
    head -n 8 "$CONF_FILE"
fi

echo ""
echo "Cuando hayas terminado `rclone config`, ejecuta para obtener las evidencias P1:"
echo "  rclone listremotes"
echo "  rclone lsd gdrive:"
echo "  rclone lsd dropbox:"
echo "  rclone about gdrive:"
echo "  rclone about dropbox:"
