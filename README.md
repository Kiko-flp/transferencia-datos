# Francisco López Pizano

## RA4 — Prácticas de transferencia de archivos (`rclone` + ProFTPD con LDAP y FTPES)

### Prerrequisitos

Antes de ejecutar los scripts de despliegue, las máquinas deben cumplir:
- **Sistema operativo:** Debian 12/13 o Ubuntu 22.04/24.04 con acceso `root` / `sudo`.
- **Topología de máquinas (`asir.lan`):**
  - `cliente`: salida a Internet (adaptador NAT) para **Tarea 1 (`rclone`)** y cliente de pruebas para **Tarea 2**.
  - `ldap` (`ldap.asir.lan`): servidor OpenLDAP (`slapd`) en `389/TCP` con base `dc=asir,dc=lan`.
  - `ftp` (`ftp.asir.lan`): servidor ProFTPD con `21/TCP` (control) y `50000-50100/TCP` (pasivo).
  - `ca` (`ca.asir.lan`): Autoridad Certificadora del RA3 para firmar el certificado SAN de `ftp.asir.lan`.
- **Paquetes requeridos:**
  - En `cliente`: `rclone`, `lftp`, `curl`, `filezilla`, `netcat-openbsd`, `nftables`, `wireshark`.
  - En `ldap`: `slapd`, `ldap-utils`.
  - En `ftp`: `proftpd-core`, `proftpd-mod-ldap`, `proftpd-mod-crypto`, `ldap-utils`, `nftables`, `openssl`.

### Esquema de infraestructura y servicios

**Leyenda:** 🟣 Importante · 🔵 Aislamiento red interna (`asir.lan`) · 🟡 Nube externa

```text
Topología de transferencia de archivos (asir.lan)
├── 🟣 cliente (NAT + red interna)
│   ├── Tarea 1: rclone + systemd timer                -> 🟡 Sincronización cifrada (crypt) con Drive / Dropbox
│   └── Tarea 2: lftp / FileZilla / curl               -> Cliente FTPES para pruebas
├── 🔵 ftp.asir.lan (ProFTPD + nftables)               -> Puerto 21/TCP (control) y 50000-50100/TCP (pasivo)
├── 🔵 ldap.asir.lan (OpenLDAP slapd :389/TCP)         -> Base dc=asir,dc=lan (ftpprofes / ftpalumnos)
└── 🔵 ca.asir.lan (CA del RA3)                        -> Firma de certificado SAN para FTPES
```

### Índice de contenido

1. [Introducción y arquitectura](puntos/01_introduccion_arquitectura.md)
2. [Tarea 1 (P1–P2): `rclone` — Remotos, copia y sincronización](puntos/02_t1_rclone_remotos_sync.md)
3. [Tarea 1 (P3–P6): Límites, cifrado `crypt`, cliente web y automatización](puntos/03_t1_limites_cifrado_web_auto.md)
4. [Tarea 2 (P1–P2): Directorio LDAP y ProFTPD base](puntos/04_t2_ldap_proftpd_base.md)
5. [Tarea 2 (P3–P5): Permisos por grupo, acceso anónimo y límites](puntos/05_t2_permisos_anonimo_limites.md)
6. [Tarea 2 (P6–P7): FTPES (TLS) y modos activo/pasivo](puntos/06_t2_ftpes_activo_pasivo.md)
7. [Tarea 2 (P8–P9): Clientes y modo de operación del servicio](puntos/07_t2_clientes_operacion_protocolo.md)
8. [Automatización y despliegue (`scripts/`)](puntos/08_automatizacion_scripts.md)

### Memorias de entrega

- [Memoria Tarea 1 (`T1-lopez.md`)](T1-lopez.md)
- [Memoria Tarea 2 (`T2-lopez.md`)](T2-lopez.md)

### Capturas de funcionamiento y verificación

#### Tarea 1 (`rclone`: remotos, Drive y automatización `systemd`)
![Remotos configurados en rclone](img/1/t1_08_config_crypt_3.png)
![Carpeta ASIR-RA4 en Google Drive](img/1/t1_11_gdrive_web_asir_ra4.png)
![Temporizador systemd y log de rclone](img/1/t1_12_systemd_timer_log.png)

#### Tarea 2 (`ProFTPD + LDAP + FTPES`)
![FileZilla FTPES](img/2/t2_01_filezilla_ftpes.png)
![Wireshark FTP plano](img/2/t2_02_wireshark_ftp_plano.png)
![Wireshark FTPES](img/2/t2_03_wireshark_ftpes.png)
![Fallo modo activo con nftables](img/2/t2_04_nftables_modo_activo.png)
![Cuota 100 MB](img/2/t2_05_cuota_100mb.png)

### Qué se ha realizado

- **Tarea 1 (`rclone`):** se han configurado los remotos `gdrive`, `dropbox` y el remoto cifrado `seguro` (`crypt`), protegiendo `rclone.conf` con contraseña, sincronizando archivos (`copy`/`check`/`sync`) y automatizando la copia diaria con un temporizador `systemd`.
- **Tarea 2 (`OpenLDAP + ProFTPD`):** se ha desplegado un directorio LDAP (`dc=asir,dc=lan`) con los grupos `ftpprofes` y `ftpalumnos`, integrado con ProFTPD mediante `mod_ldap` y estructura de permisos diferenciada (`/usuarios`, `/comun`, `/entregas` y acceso anónimo en `/pub`/`/incoming`).
- **Seguridad y límites:** se han aplicado cuotas duras de 100 MB (`mod_quotatab`), límites de velocidad (`TransferRate`), bloqueo automático ante intentos fallidos (`mod_ban`), cifrado obligatorio **FTPES** (TLSv1.2/1.3 con certificado SAN de la CA del RA3) y cortafuegos `nftables` para modo pasivo (`50000-50100`).
- **Verificación:** se han probado y capturado los flujos en Wireshark (FTP plano vs FTPES), FileZilla, `lftp`, `curl`, sesión manual con `nc` y el bloqueo del modo activo con cortafuegos en cliente.

### Licencia

Este proyecto se distribuye bajo la licencia **GNU General Public License v3.0 (GPL-3.0)**. Consulta el archivo [LICENSE](LICENSE) para más detalles.
