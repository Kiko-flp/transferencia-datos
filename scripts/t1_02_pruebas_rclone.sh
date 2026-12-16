#!/usr/bin/env bash
# ==============================================================================
# T1 - P2, P3, P4, P5: Batería de pruebas guiadas de rclone
# Ejecutar en la máquina: cliente
# ==============================================================================

set -euo pipefail

WORK_DIR="${WORK_DIR:-$HOME/ra4-rclone-pruebas}"
DROPBOX_SIM_DIR="${DROPBOX_SIM_DIR:-/root/dropbox-simulado}"
mkdir -p "$WORK_DIR"

if [[ "${1:-}" == "--simular-dropbox" ]] || ! rclone listremotes 2>/dev/null | grep -q '^dropbox:$'; then
    echo "=== [Prep] Configurando remoto simulado 'dropbox:' en $DROPBOX_SIM_DIR ==="
    mkdir -p "$DROPBOX_SIM_DIR/cifrado"
    rclone config create dropbox alias remote="$DROPBOX_SIM_DIR" >/dev/null
fi

echo "=== [P2.1] Generando lote de 20 ficheros variados + fichero >50 MB en local ==="
mkdir -p "$WORK_DIR/lote"
for i in $(seq -w 1 19); do
    printf "Fichero de prueba %s generado el %s\n" "$i" "$(date -Is)" > "$WORK_DIR/lote/doc_${i}.txt"
done
# Fichero binario de 55 MB para pruebas de transferencia y --bwlimit
dd if=/dev/urandom of="$WORK_DIR/lote/archivo_grande_55M.bin" bs=1M count=55 status=none
ls -lh "$WORK_DIR/lote" | head -n 10
echo "(Recuerda crear también un documento nativo de Google Docs dentro de gdrive:ASIR-RA4)"

echo ""
echo "=== [P2.2] Subida inicial a gdrive:ASIR-RA4 y copia hacia dropbox:ASIR-RA4 ==="
echo "Ejecutando: rclone copy \"$WORK_DIR/lote\" gdrive:ASIR-RA4 -P"
rclone copy "$WORK_DIR/lote" gdrive:ASIR-RA4 -P
echo "Ejecutando: rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4 -P"
rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4 -P
echo "Ejecutando: rclone check gdrive:ASIR-RA4 dropbox:ASIR-RA4"
rclone check gdrive:ASIR-RA4 dropbox:ASIR-RA4 || true

echo ""
echo "=== [P3.1 & P3.3] Pruebas de ancho de banda y transferencias paralelas ==="
echo "--- Copia con --bwlimit 512k ---"
rclone copyto gdrive:ASIR-RA4/archivo_grande_55M.bin dropbox:ASIR-RA4/test_512k.bin --bwlimit 512k -P --stats-one-line
echo "--- Copia con --bwlimit 2M ---"
rclone copyto gdrive:ASIR-RA4/archivo_grande_55M.bin dropbox:ASIR-RA4/test_2M.bin --bwlimit 2M -P --stats-one-line

echo "--- Ficheros pequeños: --transfers 1 vs --transfers 8 ---"
time rclone copy "$WORK_DIR/lote" dropbox:ASIR-RA4-t1 --exclude "archivo_grande_55M.bin" --transfers 1 -P --stats-one-line
time rclone copy "$WORK_DIR/lote" dropbox:ASIR-RA4-t8 --exclude "archivo_grande_55M.bin" --transfers 8 -P --stats-one-line

echo ""
echo "=== [P4] Cifrado en la nube (crypt 'seguro' sobre dropbox:cifrado) ==="
if rclone listremotes | grep -q '^seguro:$'; then
    mkdir -p "$WORK_DIR/cifrado_src"
    echo "Secreto 1" > "$WORK_DIR/cifrado_src/secreto1.txt"
    echo "Secreto 2" > "$WORK_DIR/cifrado_src/secreto2.txt"
    echo "Secreto 3" > "$WORK_DIR/cifrado_src/secreto3.txt"
    rclone copy "$WORK_DIR/cifrado_src" seguro: -P
    echo "Vista descifrada (rclone ls seguro:):"
    rclone ls seguro:
    echo "Vista cifrada real en Dropbox (rclone ls dropbox:cifrado):"
    rclone ls dropbox:cifrado
else
    echo "[AVISO] El remoto 'seguro:' no existe todavía. Créalo con 'rclone config' (tipo crypt sobre dropbox:cifrado)."
fi

echo ""
echo "[INFO] Para P5 (navegador/WebDAV/GUI/HTTPS), lanza manualmente en terminales:"
echo "  rclone serve http gdrive:ASIR-RA4 --addr :8080 --read-only --user asir --pass '***'"
echo "  rclone serve webdav dropbox:ASIR-RA4 --addr :8081 --user asir --pass '***'"
echo "  rclone rcd --rc-web-gui --rc-user asir --rc-pass '***'"
echo "  # Excelente (HTTPS con CA RA3):"
echo "  rclone serve http gdrive:ASIR-RA4 --addr :8443 --cert /etc/ssl/proftpd/ftp.asir.lan.crt --key /etc/ssl/proftpd/ftp.asir.lan.key --read-only --user asir --pass '***'"
