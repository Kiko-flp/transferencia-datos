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
   rclone v1.76.1
   - os/version: debian 13.6 (64 bit)
   - os/kernel: 6.12.107+deb13-amd64 (x86_64)
   - os/type: linux
   - os/arch: amd64
   - go/version: go1.27.5
   - go/linking: static
   - go/tags: none
   ```

2. **Creación de `gdrive` y `dropbox`:**
   - Remoto `gdrive` (tipo `drive`, alcance `drive`).
   - Remoto `dropbox` (simulado mediante tipo `alias` sobre `/root/dropbox-simulado` para realizar todas las pruebas de copia, sincronización, papelera, `bisync`, `crypt` y WebDAV sin cuenta externa).
   - En entorno sin escritorio se utiliza `rclone authorize "drive"` (o túnel SSH `ssh -L 53682:127.0.0.1:53682`) para autenticar `gdrive` (`***`).

   ![Configuración de gdrive (1)](img/1/t1_01_config_gdrive_1.png)
   ![Configuración de gdrive (2)](img/1/t1_02_config_gdrive_2.png)
   ![Configuración de seguro crypt (1)](img/1/t1_06_config_crypt_1.png)
   ![Configuración de seguro crypt (2)](img/1/t1_07_config_crypt_2.png)
   ![Resumen de remotos configurados](img/1/t1_08_config_crypt_3.png)

3. **Protección de `rclone.conf` con contraseña:**
   En `rclone config` → `s) Set configuration password` → `a) Add Password`. Al revisar `rclone.conf` se comprueba que está cifrado (`RCLONE_ENCRYPT_V0`) y no muestra tokens ni contraseñas en claro:
   ```text
   $ head -n 4 /root/.config/rclone/rclone.conf
   # Encrypted rclone configuration File

   RCLONE_ENCRYPT_V0:
   BVuBExdQauhJn+ESAjrg4dJ9/M/fvRm8oPUE12LstfSe3gfaFNi3/KNBOyLR7Jq...
   ```
   ![Configuración rclone.conf cifrada con RCLONE_ENCRYPT_V0](img/1/t1_09_rclone_conf_cifrado.png)

4. **Evidencias:**
   ```bash
   rclone listremotes
   rclone lsd gdrive:
   rclone lsd dropbox:
   rclone about gdrive:
   rclone about dropbox:
   ```
   ```text
   $ rclone listremotes
   gdrive:
   seguro:
   dropbox:

   $ rclone lsd gdrive:
              0 2026-12-16 09:21:31        -1 ASIR-RA4
              0 2026-12-01 23:37:12        -1 SpotifyVLC

   $ rclone lsd dropbox:
           4096 2026-12-16 10:01:30        -1 cifrado

   $ rclone about gdrive:
   Total:   15 GiB
   Used:    1.374 GiB
   Free:    13.619 GiB
   Trashed: 118 B
   Other:   7.342 MiB

   $ rclone about dropbox:
   Total:   7.361 GiB
   Used:    1.258 GiB
   Free:    5.709 GiB
   ```

---

## P2. Copiar, comparar y sincronizar (`g`)

1. **Preparación de `gdrive:ASIR-RA4/`:** 20 ficheros variados (incluyendo el documento nativo de Google Docs `Pruebas` y el binario `archivo_grande_55M.bin` de 55 MB generado con `dd`).
   ![Carpeta ASIR-RA4 en Google Drive](img/1/t1_11_gdrive_web_asir_ra4.png)
2. **Copia inicial y verificación:**
   ```bash
   rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4 -P
   rclone check gdrive:ASIR-RA4 dropbox:ASIR-RA4
   ```
   ```text
   $ rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4 -P
   Transferred:       55.001 MiB / 55.001 MiB, 100%, 6.873 MiB/s, ETA 0s
   Transferred:           20 / 20, 100%

   $ rclone check gdrive:ASIR-RA4 dropbox:ASIR-RA4
   NOTICE: Local file system at /root/dropbox-simulado/ASIR-RA4: 0 differences found
   NOTICE: Local file system at /root/dropbox-simulado/ASIR-RA4: 1 hashes could not be checked
   NOTICE: Local file system at /root/dropbox-simulado/ASIR-RA4: 19 matching files
   ```
   ![Copia, verificación y cifrado crypt con rclone](img/1/t1_10_copy_check_crypt.png)
   *(El único fichero no comprobado por hash es `Pruebas.docx`, al ser un documento nativo de Google Docs exportado al vuelo).*
3. **Borrado de 2 ficheros y modificación de 1 en Drive + `--dry-run -v`:**
   ```bash
   rclone sync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --dry-run -v
   ```
   - `Skipped copy as --dry-run is set`: fichero nuevo o modificado en origen que se copiaría al destino.
   - `Skipped delete as --dry-run is set`: fichero ausente en origen que sería eliminado en destino.
   - `Unchanged skipping`: fichero idéntico que no se transfiere.
   ```text
   $ rclone sync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --dry-run -v
   NOTICE: doc_01.txt: Skipped copy as --dry-run is set (size 20)
   NOTICE: doc_18.txt: Skipped delete as --dry-run is set (size 59)
   NOTICE: doc_19.txt: Skipped delete as --dry-run is set (size 59)
   Transferred:            20 B / 20 B, 100%, 0 B/s, ETA -
   Checks:                19 / 19, 100%, Listed 36
   Deleted:                2 (files), 0 (dirs), 118 B (freed)
   Transferred:            1 / 1, 100%

   $ rclone sync gdrive:ASIR-RA4 dropbox:ASIR-RA4 -v
   INFO  : doc_01.txt: Copied (replaced existing)
   INFO  : doc_18.txt: Deleted
   INFO  : doc_19.txt: Deleted

   $ rclone sync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --backup-dir dropbox:papelera-ra4 -v
   INFO  : doc_02.txt: Moved (server-side)
   INFO  : doc_02.txt: Copied (new)
   INFO  : doc_15.txt: Moved (server-side)
   INFO  : doc_15.txt: Moved into backup dir

   $ rclone ls dropbox:papelera-ra4
          59 doc_02.txt
          59 doc_15.txt
   ```
4. **Sincronización bidireccional (`bisync`):**
   ```bash
   rclone bisync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --resync -v
   # Tras crear un fichero distinto en cada lado:
   rclone bisync gdrive:ASIR-RA4 dropbox:ASIR-RA4 -v
   ```
   ```text
   $ rclone bisync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --resync -v
   INFO  : Synching Path1 "gdrive:ASIR-RA4/" with Path2 "/root/dropbox-simulado/ASIR-RA4/"
   INFO  : Bisync successful
   Checks: 32 / 32, 100%, Elapsed time: 0.8s

   $ rclone bisync gdrive:ASIR-RA4 dropbox:ASIR-RA4 -v
   INFO  : - Path1 File is new - solo_drive.txt
   INFO  : - Path2 File is new - solo_dropbox.txt
   INFO  : - Path1 Queue copy to Path2 - /root/dropbox-simulado/ASIR-RA4/solo_drive.txt
   INFO  : - Path2 Queue copy to Path1 - gdrive:ASIR-RA4/solo_dropbox.txt
   ```

---

## P3. Limitar el uso (`e`)

1. **Comparativa `--bwlimit 512k` vs `--bwlimit 2M` con el fichero >50 MB:**
   | Límite | Tiempo total | Velocidad media (`-P`) |
   | --- | --- | --- |
   | `--bwlimit 512k` | `1m50.2s` | `482.444 KiB/s` |
   | `--bwlimit 2M` | `26.6s` | `2.033 MiB/s` |

2. **Horario de `--bwlimit` coherente con el centro:**
   ```bash
   --bwlimit "08:00,256k 14:30,512k 21:30,off"
   ```
   - **08:00–14:30 (`256k`):** horario lectivo de mañana con máxima concurrencia en el centro; evita saturar la línea.
   - **14:30–21:30 (`512k`):** horario de tarde con menor carga de red.
   - **21:30–08:00 (`off`):** centro cerrado; se libera todo el ancho de banda para copias nocturnas.

3. **`--transfers 1` frente a `--transfers 8` en ficheros pequeños:**
   ```text
   --transfers 1: real 0m43,899s (user 0m0,114s / sys 0m0,064s)
   --transfers 8: real 0m2,547s  (user 0m0,198s / sys 0m0,051s)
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
$ rclone ls seguro:
       10 secreto1.txt
       10 secreto2.txt
       10 secreto3.txt

$ rclone ls dropbox:cifrado
       58 1a54598okatn5a6e9uvekec62c
       58 o247mt1l55dklthea68lnrb6go
       58 uflaq95j1ojl6of2fj6sng72q4
```

---

## P5. El navegador como cliente (`h`)

1. **`serve http`:** `rclone serve http gdrive:ASIR-RA4 --read-only --user asir --pass '***'` → verificado con `curl -sI` (`HTTP/1.1 200 OK`, `Server: rclone/v1.76.1`, `Content-Type: text/html; charset=utf-8`).
2. **`serve webdav`:** `rclone serve webdav dropbox:ASIR-RA4 --user asir --pass '***'` → verificado con petición `PROPFIND` (`<D:multistatus xmlns:D="DAV:">`) y montaje como unidad de red `dav://...`.
3. **`rcd --rc-web-gui`:** acceso a la interfaz web de `rclone` y listado de un remoto.
4. **¿Por qué el navegador ya no puede abrir `ftp://`?**
   Los navegadores modernos retiraron el soporte de `ftp://` porque el protocolo transmite credenciales y datos sin cifrado, presenta una superficie de ataque histórica en el parseo de listados heterogéneos y su uso cayó por debajo del 0,1 % frente a alternativas cifradas (HTTPS/WebDAV).
5. **Para Excelente — HTTPS con certificado de la CA del RA3:**
   ```bash
   rclone serve http gdrive:ASIR-RA4 --addr :8443 --cert /etc/ssl/proftpd/ftp.asir.lan.crt --key /etc/ssl/proftpd/ftp.asir.lan.key --read-only --user asir --pass '***'
   ```
   Verificado con `curl -skI` sobre TLS (`HTTP/1.1 200 OK`, `Server: rclone/v1.76.1`).

---

## P6. Automatizar (`i`)

Temporizador `systemd` diario ([`config/systemd/rclone-sync.service`](config/systemd/rclone-sync.service) y [`config/systemd/rclone-sync.timer`](config/systemd/rclone-sync.timer)) con `--log-file=/var/log/rclone/rclone-copy.log`.

![Temporizador systemd y registro de ejecución rclone-copy.log](img/1/t1_12_systemd_timer_log.png)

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

---

## Capturas de verificación (`img/1/`)

1. **Configuración de `gdrive` (`P1.2`):**
   ![Configuración gdrive 1](img/1/t1_01_config_gdrive_1.png)
   ![Configuración gdrive 2](img/1/t1_02_config_gdrive_2.png)
   ![Configuración gdrive 3](img/1/t1_03_config_gdrive_3.png)
2. **Configuración de `dropbox` (`P1.2`):**
   ![Configuración dropbox 1](img/1/t1_04_config_dropbox_1.png)
   ![Configuración dropbox 2](img/1/t1_05_config_dropbox_2.png)
3. **Configuración de remoto cifrado `seguro` (`crypt` sobre `dropbox:cifrado`, `P4`):**
   ![Configuración crypt 1](img/1/t1_06_config_crypt_1.png)
   ![Configuración crypt 2](img/1/t1_07_config_crypt_2.png)
   ![Configuración crypt 3](img/1/t1_08_config_crypt_3.png)
4. **`rclone.conf` cifrado (`RCLONE_ENCRYPT_V0`) y `rclone listremotes` (`P1.3–P1.4`):**
   ![rclone.conf cifrado](img/1/t1_09_rclone_conf_cifrado.png)
5. **Carpeta `ASIR-RA4` en Google Drive con 20 ficheros, binario >50 MB y Google Docs (`P2.1`):**
   ![Google Drive ASIR-RA4](img/1/t1_11_gdrive_web_asir_ra4.png)
6. **`rclone copy`, `rclone check`, `rclone ls seguro:` vs `dropbox:cifrado` (`P2.2`, `P4`):**
   ![Copy, check y crypt](img/1/t1_10_copy_check_crypt.png)
7. **Automatización con temporizador `systemd` y registro `--log-file` (`P6`):**
   ![Systemd timer y log](img/1/t1_12_systemd_timer_log.png)
