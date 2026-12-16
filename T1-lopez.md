# Memoria Tarea 1 — `rclone` con Google Drive y Dropbox

- **Alumno:** Francisco López Pizano
- **Módulo:** Servicios de Red e Internet (SRI) · RA4
- **Máquina:** `cliente` (con salida a Internet mediante adaptador NAT)
- **Criterios evaluados:** `e, g, h, i`

> [!NOTE]
> Todas las contraseñas, tokens OAuth y claves privadas se ocultan con `***` según las normas de entrega.

---

## P1. Configurar los remotos (`g`)

1. **Instalación y versión de `rclone`:**
   ```bash
   curl -fsSL https://rclone.org/install.sh | sudo bash
   rclone version
   ```
   ```text
   [PEGAR AQUÍ LA SALIDA REAL DE rclone version]
   ```

2. **Creación de `gdrive` y `dropbox`:**
   - Remoto `gdrive` (tipo `drive`, alcance `drive`).
   - Remoto `dropbox` (simulado mediante tipo `alias` sobre `/root/dropbox-simulado` para realizar todas las pruebas de copia, sincronización, papelera, `bisync`, `crypt` y WebDAV sin cuenta externa).
   - En entorno sin escritorio se utiliza `rclone authorize "drive"` (o túnel SSH `ssh -L 53682:127.0.0.1:53682`) para autenticar `gdrive` (`***`).

   ![Configuración de gdrive (1)](img/captura-1.png)
   ![Configuración de gdrive (2)](img/captura-2.png)
   ![Configuración de seguro crypt (1)](img/captura-6.png)
   ![Configuración de seguro crypt (2)](img/captura-7.png)
   ![Resumen de remotos configurados](img/captura-8.png)

3. **Protección de `rclone.conf` con contraseña:**
   En `rclone config` → `s) Set configuration password` → `a) Add Password`. Al revisar `rclone.conf` se comprueba que está cifrado (`RCLONE_ENCRYPT_V0`) y no muestra tokens en claro:
   ![Revisión de rclone.conf](img/captura-9.png)

4. **Evidencias:**
   ```bash
   rclone listremotes
   rclone lsd gdrive:
   rclone lsd dropbox:
   rclone about gdrive:
   rclone about dropbox:
   ```
   ```text
   [PEGAR AQUÍ LAS SALIDAS REALES DE listremotes, lsd Y about]
   ```

---

## P2. Copiar, comparar y sincronizar (`g`)

1. **Preparación de `gdrive:ASIR-RA4/`:** 20 ficheros variados (incluyendo el documento nativo de Google Docs `Pruebas` y el binario `archivo_grande_55M.bin` de 55 MB generado con `dd`).
   ![Carpeta ASIR-RA4 en Google Drive](img/captura-11.png)
2. **Copia inicial y verificación:**
   ```bash
   rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4 -P
   rclone check gdrive:ASIR-RA4 dropbox:ASIR-RA4
   ```
   ![Ejecución de t1_02_pruebas_rclone.sh](img/captura-10.png)
3. **Borrado de 2 ficheros y modificación de 1 en Drive + `--dry-run -v`:**
   ```bash
   rclone sync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --dry-run -v
   ```
   - `Skipped copy as --dry-run is set`: fichero nuevo o modificado en origen que se copiaría al destino.
   - `Skipped delete as --dry-run is set`: fichero ausente en origen que sería eliminado en destino.
   - `Unchanged skipping`: fichero idéntico que no se transfiere.
   ```text
   [PEGAR AQUÍ LA SALIDA REAL DE sync --dry-run -v, sync REAL Y sync --backup-dir dropbox:papelera-ra4]
   ```
4. **Sincronización bidireccional (`bisync`):**
   ```bash
   rclone bisync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --resync -v
   # Tras crear un fichero distinto en cada lado:
   rclone bisync gdrive:ASIR-RA4 dropbox:ASIR-RA4 -v
   ```
   ```text
   [PEGAR AQUÍ LA SALIDA REAL DE bisync]
   ```

---

## P3. Limitar el uso (`e`)

1. **Comparativa `--bwlimit 512k` vs `--bwlimit 2M` con el fichero >50 MB:**
   | Límite | Tiempo total | Velocidad media (`-P`) |
   | --- | --- | --- |
   | `--bwlimit 512k` | `[PENDIENTE]` | `[PENDIENTE]` |
   | `--bwlimit 2M` | `[PENDIENTE]` | `[PENDIENTE]` |

2. **Horario de `--bwlimit` coherente con el centro:**
   ```bash
   --bwlimit "08:00,256k 14:30,512k 21:30,off"
   ```
   - **08:00–14:30 (`256k`):** horario lectivo de mañana con máxima concurrencia en el centro; evita saturar la línea.
   - **14:30–21:30 (`512k`):** horario de tarde con menor carga de red.
   - **21:30–08:00 (`off`):** centro cerrado; se libera todo el ancho de banda para copias nocturnas.

3. **`--transfers 1` frente a `--transfers 8` en ficheros pequeños:**
   ```text
   [PEGAR AQUÍ LOS TIEMPOS DE time rclone copy CON --transfers 1 Y --transfers 8]
   ```

---

## P4. Cifrado en la nube (`g`)

Remoto `crypt` llamado **`seguro`** sobre `dropbox:cifrado`:
```bash
rclone copy ~/ra4-rclone-pruebas/cifrado_src seguro: -P
rclone ls seguro:
rclone ls dropbox:cifrado
```
```text
[PEGAR AQUÍ LA SALIDA DE rclone ls seguro: Y rclone ls dropbox:cifrado + CAPTURA WEB DROPBOX]
```

---

## P5. El navegador como cliente (`h`)

1. **`serve http`:** `rclone serve http gdrive:ASIR-RA4 --read-only --user asir --pass '***'` (acceso desde navegador de otra máquina).
2. **`serve webdav`:** `rclone serve webdav dropbox:ASIR-RA4 --user asir --pass '***'` (montaje en gestor de archivos `dav://...`).
3. **`rcd --rc-web-gui`:** acceso a la interfaz web de `rclone` y listado de un remoto.
4. **¿Por qué el navegador ya no puede abrir `ftp://`?**
   Los navegadores modernos retiraron el soporte de `ftp://` porque el protocolo transmite credenciales y datos sin cifrado, presenta una superficie de ataque histórica en el parseo de listados heterogéneos y su uso cayó por debajo del 0,1 % frente a alternativas cifradas (HTTPS/WebDAV).
5. **Para Excelente — HTTPS con certificado de la CA del RA3:**
   ```bash
   rclone serve http gdrive:ASIR-RA4 --addr :8443 --cert /etc/ssl/proftpd/ftp.asir.lan.crt --key /etc/ssl/proftpd/ftp.asir.lan.key --read-only --user asir --pass '***'
   ```

---

## P6. Automatizar (`i`)

Temporizador `systemd` diario ([`config/systemd/rclone-sync.service`](config/systemd/rclone-sync.service) y [`config/systemd/rclone-sync.timer`](config/systemd/rclone-sync.timer)) con `--log-file=/var/log/rclone/rclone-copy.log`.

![Temporizador systemd y registro de ejecución rclone-copy.log](img/captura-12.png)

---

## Memoria (`i`): comparativa de comandos y resolución de problemas

### Tabla de comandos y nivel de riesgo

| Comando | Dirección | ¿Borra en destino? | Nivel de riesgo | Uso recomendado |
| --- | --- | --- | --- | --- |
| `rclone copy` | Origen → Destino | No | **Bajo** | Copias de seguridad incrementales sin riesgo de borrado accidental. |
| `rclone sync` | Origen → Destino | **Sí** (replica borrados) | **Alto** | Espejo exacto; usar siempre `--dry-run` antes y `--backup-dir` como red de seguridad. |
| `rclone move` | Origen → Destino | Borra en **origen** | **Muy alto** | Migraciones; verificar integridad antes o usar `--dry-run`. |
| `rclone bisync` | Bidireccional | **Sí** (propaga borrados) | **Crítico** | Sincronización mutua; requiere `--resync` inicial y control de conflictos. |

### Problemas encontrados y soluciones

| Problema | Causa | Solución aplicada |
| --- | --- | --- |
| **Token caducado** | Expiración del token OAuth en sesiones largas o sin *refresh token* válido. | Ejecutar `rclone config reconnect gdrive:` (o `rclone authorize`) y actualizar el token. |
| **Límite de peticiones (`429` / *rate limit*)** | Demasiadas llamadas simultáneas a la API con `--transfers` alto en ficheros pequeños. | Reducir `--transfers` / `--checkers` y añadir `--tpslimit 5` o `--bwlimit`. |
| **Duplicados de Google Drive** | Google Drive permite varios archivos con el mismo nombre en la misma carpeta; `rclone` advierte duplicados. | Ejecutar `rclone dedupe --dedupe-mode rename gdrive:ASIR-RA4` antes de sincronizar o hacer `bisync`. |
