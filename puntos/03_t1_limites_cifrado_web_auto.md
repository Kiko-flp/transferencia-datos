# 3. Tarea 1 (P3–P6): Límites, cifrado `crypt`, cliente web y automatización

## 3.1 P3. Limitar el uso (`e`)

### 1. Límite de ancho de banda (`--bwlimit`)
Se repite la copia del fichero de >50 MB midiendo tiempo y velocidad con `-P`:
```bash
rclone copyto gdrive:ASIR-RA4/archivo_grande_55M.bin dropbox:ASIR-RA4/test_512k.bin --bwlimit 512k -P
rclone copyto gdrive:ASIR-RA4/archivo_grande_55M.bin dropbox:ASIR-RA4/test_2M.bin --bwlimit 2M -P
```
- Con `--bwlimit 512k` (~512 KiB/s), 55 MiB tardan ~110 segundos.
- Con `--bwlimit 2M` (~2 MiB/s), 55 MiB tardan ~28 segundos.

### 2. Horario de `--bwlimit` coherente con el centro
Para no saturar la línea del centro durante las clases de mañana y tarde, se define una tabla horaria:
```bash
--bwlimit "08:00,256k 14:30,512k 21:30,off"
```
**Justificación:** de `08:00` a `14:30` (horario lectivo de mañana) se limita a `256 KiB/s` para no perjudicar la navegación ni las prácticas de aula; de `14:30` a `21:30` (tarde) se permite `512 KiB/s`; a partir de las `21:30` (centro cerrado) se libera (`off`) para aprovechar el máximo ancho de banda nocturno en copias pesadas.

### 3. Transferencias paralelas (`--transfers`)
Comparativa con los ficheros pequeños:
```bash
time rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4-t1 --exclude "*.bin" --transfers 1 -P
time rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4-t8 --exclude "*.bin" --transfers 8 -P
```
Con `--transfers 8` se reduce notablemente el tiempo total al paralelizar las peticiones HTTP/API de ficheros pequeños, aunque aumenta el riesgo de recibir errores `429 Too Many Requests` si el proveedor aplica *rate limiting*.

---

## 3.2 P4. Cifrado en la nube (`g`)

Se crea un remoto `crypt` llamado **`seguro`** apuntando a `dropbox:cifrado`, con cifrado de contenido y de nombres de fichero (`filename_encryption = standard`).
```bash
rclone copy ~/ra4-rclone-pruebas/cifrado_src seguro: -P
rclone ls seguro:
rclone ls dropbox:cifrado
```
- En la **web de Dropbox** (o en `/root/dropbox-simulado/cifrado` en modo simulado) y con `rclone ls dropbox:cifrado` solo se ven nombres aleatorios ilegibles y contenido cifrado.
- Con `rclone ls seguro:` se muestran los nombres y tamaños originales descifrados al vuelo.

---

## 3.3 P5. El navegador como cliente (`h`)

### 1. Servidor HTTP de solo lectura
```bash
rclone serve http gdrive:ASIR-RA4 --addr 0.0.0.0:8080 --read-only --user asir --pass '***'
```
Desde otra máquina se accede a `http://<IP-cliente>:8080` introduciendo usuario y contraseña.

### 2. Servidor WebDAV y montaje en gestor de archivos
```bash
rclone serve webdav dropbox:ASIR-RA4 --addr 0.0.0.0:8081 --user asir --pass '***'
```
En el gestor de archivos (Nautilus/Dolphin) se conecta a `dav://<IP-cliente>:8081` para navegar por la nube como una unidad local.

### 3. Interfaz web `rclone rcd --rc-web-gui`
```bash
rclone rcd --rc-web-gui --rc-user asir --rc-pass '***'
```
Desde el navegador se accede a la GUI de control remoto y se lista un remoto desde el explorador integrado.

### 4. ¿Por qué el navegador ya no puede abrir `ftp://`?
Los navegadores modernos (Chrome/Chromium desde la versión 88, Firefox desde la versión 90) eliminaron el soporte nativo del protocolo `ftp://` por tres motivos principales:
1. **Inseguridad:** FTP clásico transmite credenciales y datos en texto plano sin cifrado ni autenticación de servidor.
2. **Superficie de ataque y mantenimiento:** el código de análisis de listados FTP heterogéneos (`LIST`) presentaba vulnerabilidades históricas y escaso uso (<0,1 % del tráfico web).
3. **Alternativas seguras:** el tráfico web se ha estandarizado sobre HTTPS/WebDAV/SFTP.

### 5. Para Excelente: servir con HTTPS usando certificado de la CA del RA3
```bash
rclone serve http gdrive:ASIR-RA4 \
  --addr 0.0.0.0:8443 \
  --cert /etc/ssl/proftpd/ftp.asir.lan.crt \
  --key /etc/ssl/proftpd/ftp.asir.lan.key \
  --read-only --user asir --pass '***'
```
Importando el certificado raíz de la CA del RA3 en el navegador cliente, la conexión `https://...:8443` aparece verificada sin advertencias de certificado autofirmado.

---

## 3.4 P6. Automatizar (`i`)

Se instala el servicio [`config/systemd/rclone-sync.service`](../config/systemd/rclone-sync.service) y el temporizador [`config/systemd/rclone-sync.timer`](../config/systemd/rclone-sync.timer) mediante [`scripts/t1_03_automatizar_systemd.sh`](../scripts/t1_03_automatizar_systemd.sh):
```bash
sudo ./scripts/t1_03_automatizar_systemd.sh
sudo systemctl start rclone-sync.service
cat /var/log/rclone/rclone-copy.log
```
