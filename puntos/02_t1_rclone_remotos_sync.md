# 2. Tarea 1 (P1–P2): `rclone` — Remotos, copia y sincronización

## 2.1 P1. Configurar los remotos (`g`)

### 1. Instalación y versión
En la máquina `cliente` (con adaptador NAT y salida a Internet) se instala la última versión oficial de `rclone`:
```bash
curl -fsSL https://rclone.org/install.sh | sudo bash
rclone version
```
*(También automatizado en [`scripts/t1_01_instalar_rclone.sh`](../scripts/t1_01_instalar_rclone.sh)).*

### 2. Creación de `gdrive` y `dropbox` (real o simulado)
Con `rclone config` se crean dos remotos:
- **`gdrive`**: tipo `drive` (Google Drive), alcance `1` (`drive` — acceso completo a Drive).
- **`dropbox`**:
  - *Modo real:* tipo `dropbox`.
  - *Modo simulado (sin cuenta de Dropbox):* tipo `alias` apuntando a `/root/dropbox-simulado` (`rclone config create dropbox alias remote=/root/dropbox-simulado`). Permite ejecutar exactamente los mismos comandos `copy`, `check`, `sync --backup-dir`, `bisync`, `crypt` (`seguro:`), `serve webdav` y `systemd` sobre un segundo almacenamiento independiente.

Si la máquina `cliente` no dispone de entorno gráfico ni navegador, se ejecuta `rclone authorize "drive"` y `rclone authorize "dropbox"` en un equipo con navegador y se pega el token JSON resultante (ocultando los tokens con `***` en cualquier memoria).

### 3. Protección de `rclone.conf` con contraseña
En `rclone config`, se selecciona `s) Set configuration password` → `a) Add Password`. Al inspeccionar el fichero de configuración (`rclone config file`):
```text
# Versión cifrada de ~/.config/rclone/rclone.conf
# RCLONE_ENCRYPT_V0:
***
```
De este modo los tokens OAuth dejan de almacenarse en texto plano.

### 4. Evidencias de P1
```bash
rclone listremotes
rclone lsd gdrive:
rclone lsd dropbox:
rclone about gdrive:
rclone about dropbox:
```

---

## 2.2 P2. Copiar, comparar y sincronizar (`g`)

### 1. Preparación del directorio `ASIR-RA4/`
En Google Drive se crea `gdrive:ASIR-RA4/` con al menos 20 ficheros variados, incluyendo:
- Un documento nativo de Google Docs (ej. `Memoria_RA4` sin extensión en Drive).
- Un fichero binario de más de 50 MB (ej. `archivo_grande_55M.bin`).

### 2. Copia inicial y verificación de integridad
```bash
rclone copy gdrive:ASIR-RA4 dropbox:ASIR-RA4 -P
rclone check gdrive:ASIR-RA4 dropbox:ASIR-RA4
```
> [!NOTE]
> Los documentos nativos de Google (`gdoc`, `gsheet`) tienen tamaño `-1` en la API de Drive y `rclone` los exporta (por defecto a `.docx`/`.xlsx`) al copiarlos a otro remoto, por lo que `rclone check` puede señalar diferencias de hash/tamaño en esos documentos nativos aunque los ficheros binarios coincidan.

### 3. Simulación `--dry-run`, `sync` real y `--backup-dir`
Tras borrar 2 ficheros en `gdrive:ASIR-RA4` y modificar otro:
```bash
rclone sync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --dry-run -v
```
En la salida de `--dry-run -v`:
- `Skipped copy as --dry-run is set`: fichero nuevo o modificado en origen que se copiaría al destino.
- `Skipped delete as --dry-run is set`: fichero que ya no existe en origen y **se eliminaría** del destino.
- `Unchanged skipping`: fichero idéntico en origen y destino.

Tras comprobar que no se borran datos no deseados, se ejecuta el `sync` real y posteriormente se repite protegiendo los borrados/sobrescrituras con papelera:
```bash
rclone sync gdrive:ASIR-RA4 dropbox:ASIR-RA4 -v
rclone sync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --backup-dir dropbox:papelera-ra4 -v
```

### 4. Sincronización bidireccional (`bisync`)
Inicialización obligatoria de estados con `--resync`:
```bash
rclone bisync gdrive:ASIR-RA4 dropbox:ASIR-RA4 --resync -v
```
Después se crea un fichero distinto en cada nube (ej. `solo_drive.txt` en `gdrive:ASIR-RA4` y `solo_dropbox.txt` en `dropbox:ASIR-RA4`) y se lanza sin `--resync`:
```bash
rclone bisync gdrive:ASIR-RA4 dropbox:ASIR-RA4 -v
```
Ambas nubes terminan teniendo ambos ficheros nuevos.
