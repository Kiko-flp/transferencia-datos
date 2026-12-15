# 8. Automatización y despliegue (`scripts/`)

Todos los scripts de despliegue y verificación se encuentran en [`scripts/`](../scripts/).

## 8.0 Scripts maestros por tarea (`setup-t1.sh` y `setup-t2.sh`)

- **Tarea 1 completa ([`scripts/setup-t1.sh`](../scripts/setup-t1.sh)):** ejecuta en una orden la instalación de `rclone`, las pruebas P2–P5 (si `gdrive:` y `dropbox:` ya están configurados) y el temporizador `systemd`:
  ```bash
  chmod +x scripts/*.sh
  sudo ./scripts/setup-t1.sh
  ```
- **Tarea 2 completa ([`scripts/setup-t2.sh`](../scripts/setup-t2.sh)):** ejecuta en una orden el backup, OpenLDAP, ProFTPD base, FTPES con CA del RA3, `nftables` y la verificación final:
  ```bash
  sudo ./scripts/setup-t2.sh              # Todo en la misma máquina
  sudo ./scripts/setup-t2.sh --solo ldap  # En máquina ldap
  sudo ./scripts/setup-t2.sh --solo ftp   # En máquina ftp
  ```

## 8.1 Scripts de la Tarea 1 (`rclone`)

1. [`scripts/t1_01_instalar_rclone.sh`](../scripts/t1_01_instalar_rclone.sh): instala `rclone`, muestra `rclone version` y guía la creación de `gdrive`, `dropbox` y la protección con contraseña de `rclone.conf`.
2. [`scripts/t1_02_pruebas_rclone.sh`](../scripts/t1_02_pruebas_rclone.sh): genera el lote de 20 ficheros + 55 MB, ejecuta `copy`, `check`, `--bwlimit 512k`/`2M`, `--transfers 1` vs `8` y pruebas de `crypt` (`seguro:`).
3. [`scripts/t1_03_automatizar_systemd.sh`](../scripts/t1_03_automatizar_systemd.sh): instala `rclone-sync.service` y `rclone-sync.timer` en `/etc/systemd/system/` y los habilita.

## 8.2 Scripts de la Tarea 2 (`ProFTPD + LDAP`)

Orden de ejecución en las máquinas correspondientes:

1. **En `ldap`:**
   ```bash
   sudo ./scripts/t2_01_setup_ldap.sh
   ```
   Instala `slapd`, genera hashes `{SSHA}` reales con `slappasswd`, carga [`config/ldap/base.ldif`](../config/ldap/base.ldif) y verifica `dc=asir,dc=lan`.

2. **En `ftp` (fase base para captura FTP plano antes de TLS):**
   ```bash
   sudo ./scripts/t2_02_setup_proftpd.sh
   ```
   Instala `proftpd-core`, `proftpd-mod-ldap`, `proftpd-mod-crypto`, crea `/srv/ftp/{usuarios,comun,entregas,pub/incoming}`, inicializa la cuota de 100 MB para `ftpalumnos` y aplica `10-base.conf`..`50-limites-cuotas.conf`.

3. **En `ftp` (fase FTPES + `nftables`):**
   ```bash
   # Opcional si ya tienes la CA del RA3 en otra ruta:
   export CA_CERT=/ruta/ca-ra3.crt CA_KEY=/ruta/ca-ra3.key
   sudo -E ./scripts/t2_03_certificado_ftpes.sh
   ```
   Firma el certificado SAN de `ftp.asir.lan`, activa `60-tls.conf` (`TLSRequired on`) y carga `config/nftables/ftp-server.nft`.

4. **Verificación integral:**
   ```bash
   sudo ./scripts/t2_04_verificar_todo.sh
   ```
