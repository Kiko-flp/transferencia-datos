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

### Estructura del repositorio

```text
transferencia-datos/
├── README.md                          # Índice general y prerrequisitos
├── T1-lopez.md                        # Memoria entregable Tarea 1 (rclone Drive + Dropbox)
├── T2-lopez.md                        # Memoria entregable Tarea 2 (ProFTPD + LDAP + FTPES)
├── config/                            # Ficheros de configuración comentados
│   ├── ldap/                          # base.ldif (dc=asir,dc=lan, ftpprofes/ftpalumnos)
│   ├── proftpd/conf.d/                # 10-base, 20-ldap, 30-permisos, 40-anonimo, 50-limites-cuotas, 60-tls
│   ├── nftables/                      # ftp-server.nft, cliente-drop-in.nft
│   └── systemd/                       # rclone-sync.service, rclone-sync.timer
├── puntos/                            # Documentación detallada por apartados (01 a 08)
├── img/                               # Capturas de terminal, navegador y Wireshark
└── scripts/                           # setup-t1.sh, setup-t2.sh y scripts modulares T1/T2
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

*(Añadir en `img/` las capturas reales tras ejecutar los scripts en las MVs).*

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

### Uso rápido

```bash
# 1. Clonar el repositorio
git clone https://github.com/Kiko-flp/transferencia-datos.git
cd transferencia-datos

# 2. Desplegar Tarea 1 (rclone) o Tarea 2 (ProFTPD + LDAP + FTPES)
sudo ./scripts/setup-t1.sh
sudo ./scripts/setup-t2.sh
```

### Licencia

Este proyecto se distribuye bajo la licencia **GNU General Public License v3.0 (GPL-3.0)**. Consulta el archivo [LICENSE](LICENSE) para más detalles.
