# Memoria Tarea 2 — ProFTPD con usuarios virtuales LDAP y FTPES

- **Alumno:** Francisco López Pizano
- **Módulo:** Servicios de Red e Internet (SRI) · RA4
- **Máquinas:** `ftp` (`ftp.asir.lan`), `ldap` (`ldap.asir.lan`), `ca` (`ca.asir.lan`), `cliente`
- **Criterios evaluados:** `a, b, c, d, e, f, g, i`

> [!NOTE]
> Todas las contraseñas y claves privadas se ocultan con `***` según las normas de entrega.

---

## P1–P2. Directorio LDAP (`c`) e Instalación base ProFTPD (`b`)

- **Directorio LDAP:** `slapd` en `ldap.asir.lan` con base `dc=asir,dc=lan`, OUs `usuarios` y `grupos`, grupos `ftpprofes` (`5001`) y `ftpalumnos` (`5002`) y 2 usuarios por grupo con `posixAccount`, `loginShell: /usr/sbin/nologin` y `{SSHA}***` ([`config/ldap/base.ldif`](config/ldap/base.ldif)).
- **ProFTPD:** paquetes `proftpd-core`, `proftpd-mod-ldap`, `proftpd-mod-crypto`, configuración modular en `/etc/proftpd/conf.d/` ([`10-base.conf`](config/proftpd/conf.d/10-base.conf) y [`20-ldap.conf`](config/proftpd/conf.d/20-ldap.conf)).

```text
$ getent passwd alumno1
(vacío, código de retorno 2)

$ ldapsearch -x -H ldap://ldap.asir.lan -b dc=asir,dc=lan "(objectClass=posixAccount)" uid uidNumber gidNumber homeDirectory loginShell
# profe1, usuarios, asir.lan
dn: uid=profe1,ou=usuarios,dc=asir,dc=lan
uid: profe1 / uidNumber: 10001 / gidNumber: 5001 / homeDirectory: /srv/ftp/usuarios/profe1 / loginShell: /usr/sbin/nologin
# profe2, usuarios, asir.lan
dn: uid=profe2,ou=usuarios,dc=asir,dc=lan
uid: profe2 / uidNumber: 10002 / gidNumber: 5001 / homeDirectory: /srv/ftp/usuarios/profe2 / loginShell: /usr/sbin/nologin
# alumno1, usuarios, asir.lan
dn: uid=alumno1,ou=usuarios,dc=asir,dc=lan
uid: alumno1 / uidNumber: 10003 / gidNumber: 5002 / homeDirectory: /srv/ftp/usuarios/alumno1 / loginShell: /usr/sbin/nologin
# alumno2, usuarios, asir.lan
dn: uid=alumno2,ou=usuarios,dc=asir,dc=lan
uid: alumno2 / uidNumber: 10004 / gidNumber: 5002 / homeDirectory: /srv/ftp/usuarios/alumno2 / loginShell: /usr/sbin/nologin

$ sudo proftpd -t
Syntax check complete.
$ sudo systemctl status proftpd --no-pager
Active: active (running) (proftpd: (accepting connections))
```

---

## P3–P4. Permisos por grupo (`c`) y Acceso anónimo (`d`)

### Tabla Directorio × Grupo × Permiso

| Directorio | `ftpprofes` (`5001`) | `ftpalumnos` (`5002`) | `anonymous` (`ftp`) |
| --- | --- | --- | --- |
| `/srv/ftp/usuarios/<propio>` | Lectura, escritura, listado | Lectura, escritura, listado | Sin acceso |
| `/srv/ftp/usuarios/<ajeno>` | Denegado (Unix `750`) | Denegado (Unix `750`) | Sin acceso |
| `/srv/ftp/comun` | Lectura y escritura (`READ`, `WRITE`) | Solo lectura (`STOR` → `550`) | Sin acceso |
| `/srv/ftp/entregas` | Completo (`READ`, `DIRS`, `WRITE`) | Solo subida (`STOR`/`APPE`); `LIST` → `550` | Sin acceso |
| `/srv/ftp/pub` | — | — | Solo lectura (`STOR` → `550`) |
| `/srv/ftp/pub/incoming` | — | — | Solo subida (`STOR` OK; `LIST` → `550`) |

---

## P5. Límites (`e`)

- **Cuota dura 100 MB (`ftpalumnos`):** `mod_quotatab` + `mod_quotatab_file` (`ftpquota`). Consulta con `SITE QUOTA` y rechazo `552` al superarla.
- **`TransferRate`:** `100 KB/s` (anónimo), `500 KB/s` (`ftpalumnos`), `5000 KB/s` (`ftpprofes`).
- **`MaxClientsPerHost 3` / `MaxLoginAttempts 3` / `mod_ban`:** bloqueo registrado en `/var/log/proftpd/ban.log`.

```text
$ curl -v -Q "SITE QUOTA" -u "alumno1:***" ftp://172.26.24.226/
< 200-El cupo de esta sesión en este momento es [actual/límite]:
<  Nombre: ftpalumnos
<  Tipo de cupo: Grupo
<  Por sesión: Falso
<  Tipo de límite: Duro
<    Subido Mb:		0.00/100.00

# TransferRate real medido con curl para ftpalumnos (500 KB/s):
100 105.0M ... 501.5k (tiempo: 3m34s)

# /var/log/proftpd/ban.log tras provocar MaxLoginAttempts:
530 Demasiados intentos fallidos. IP bloqueada 10 min.
mod_ban/0.8[2415]: added ban event for MaxLoginAttempts
mod_ban/0.8[2416]: added MaxLoginAttempts-triggered autoban for host '172.26.10.209'
mod_ban/0.8[2417]: login from host '172.26.10.209' denied due to host ban
```

*(Pendiente si se desea evidenciar también el `552` exacto al subir >100 MB tras activar `QuotaEngine` y la captura de `TransferRate` para anónimo/profesores).*

---

## P6–P7. FTPES (`b`) y Modos activo/pasivo (`f`)

- **Certificado SAN:** `ftp.asir.lan` firmado por la CA del RA3 ([`60-tls.conf`](config/proftpd/conf.d/60-tls.conf), `TLSRequired on`, `TLSv1.2 TLSv1.3`).
- **Wireshark:** captura en FTP plano (se ven `USER` y `PASS ***` en claro) frente a FTPES (cifrado tras `AUTH TLS` / `234`).
- **Activo/pasivo + `nftables`:** `PassivePorts 50000 50100` ([`ftp-server.nft`](config/nftables/ftp-server.nft)).
  - Ejemplo cálculo `227`: `227 Entering Passive Mode (192,168,10,20,195,88)` → `(195 × 256) + 88 = 50008`.
  - Con [`cliente-drop-in.nft`](config/nftables/cliente-drop-in.nft) en `cliente`: **falla el modo activo** porque el servidor no puede abrir la conexión de datos entrante hacia el cliente; el **modo pasivo funciona** porque todas las conexiones las inicia el cliente.

---

## P8–P9. Clientes (`g`) y Modo de operación del servicio (`a`)

- **Clientes:** mismas operaciones (listar, subir, descargar) con `lftp`, `curl` y FileZilla (FTP explícito sobre TLS).
  ```text
  $ lftp -e "set ftp:ssl-force true; set ftp:ssl-protect-data true; set ssl:verify-certificate false; ls /comun; put /etc/hostname -o /comun/hostname_lftp.txt; get /comun/hostname_lftp.txt -o /tmp/descarga_lftp.txt; quit" -u profe1,'***' ftp://ftp.asir.lan
  -rw-r--r--   1 profe1   ftpprofes       16 Dec 18 09:56 apuntes.txt
  9 bytes transferred
  9 bytes transferred
  ```
- **Para Excelente (`nc` en FTP plano):** conexión manual al puerto `21` (`USER`, `PASS`, `PASV`, `LIST`) y apertura manual del puerto de datos devuelto por `227` (`195*256 + 133 = 50053`):
  ```text
  < 220 Servidor FTP ASIR - RA4
  > USER profe1
  < 331 Contraseña necesaria para profe1
  > PASS ***
  < 230 Usuario profe1 conectado
  > PASV
  < 227 Entering Passive Mode (172,26,24,226,195,133).
  [DATA] Calculado puerto: 195*256 + 133 = 50053
  > LIST /comun
  < 150 Abriendo conexión de datos en modo ASCII para file list
  [DATA] -rw-r--r--   1 profe1   ftpprofes       16 Dec 18 09:56 apuntes.txt
  < 226 Transferencia completada
  < 221 Hasta luego
  ```
- **Esquema de sesión completa y tabla de ≥6 órdenes:** documentados en [`puntos/07_t2_clientes_operacion_protocolo.md`](puntos/07_t2_clientes_operacion_protocolo.md).
- **Por qué 2 conexiones y 1 nueva por transferencia:** separación de señalización y flujo de datos; en *stream mode* el fin de fichero (`EOF`) se señala cerrando la conexión TCP de datos (`FIN`).
- **Para Excelente (`TYPE A` vs `TYPE I` y FTPES vs SFTP):** `TYPE A` altera `0x0A` → `0x0D 0x0A` y corrompe binarios (`.zip`/`.png`/ELF); **FTPES** se integra nativamente con ProFTPD (`mod_ldap`, `mod_quotatab`, anónimo), mientras que **SFTP** simplifica enormemente el cortafuegos al usar un único puerto `22/TCP`.

---

## Memoria (`i`): Tabla de pruebas y problemas resueltos

### Tabla de pruebas

| Requisito | Orden | Salida esperada | Salida obtenida |
| --- | --- | --- | --- |
| P1 · LDAP remoto | `ldapsearch -x -H ldap://ldap.asir.lan -b dc=asir,dc=lan` | Listado de OUs, grupos y 4 usuarios | `result: 0 Success` (`numEntries: 4` usuarios + 2 grupos + 2 OUs) |
| P2 · Usuario virtual | `getent passwd alumno1` (en `ftp`) | Vacío (código 2) | Vacío (código `2`) |
| P3 · Subir a `comun` (`alumno1`) | `curl -T - -u alumno1:*** ftp://172.26.24.226//comun/` | `550 Permission denied` | `FTP_CODE:550` |
| P3 · Subir a `comun` (`profe1`) | `curl -T - -u profe1:*** ftp://172.26.24.226//comun/apuntes.txt` | `226 Transfer complete` | `FTP_CODE:226` |
| P3 · Subir a `entregas` (`alumno1`) | `curl -T - -u alumno1:*** ftp://172.26.24.226//entregas/tarea1.txt` | `226 Transfer complete` | `FTP_CODE:226` |
| P3 · Listar `entregas` (`alumno1`) | `curl -u alumno1:*** ftp://172.26.24.226//entregas/` | Listado bloqueado / vacío | `0 bytes` (no lista archivos; `profe1` sí ve `tarea1.txt`) |
| P4 · Anónimo `pub` / `incoming` | `GET bienvenida.txt`, `STOR` en `pub`, `STOR` en `incoming`, `LIST incoming` | Lectura OK, `550` en `pub`, `226` en `incoming`, `LIST` bloqueado | `bienvenida.txt` OK, `STOR pub` `550`, `STOR incoming` `226`, `LIST incoming` `0 bytes` |
| P5 · Cuota 100 MB | `SITE QUOTA` con `alumno1` | Cuota dura `100.00 Mb` | `Subido Mb: 0.00/100.00` (`Duro`) |
| P5 · `mod_ban` | 2 sesiones con 3 fallos de login | IP bloqueada en `ban.log` | `530 Demasiados intentos fallidos. IP bloqueada 10 min.` |
| P6 · FTPES obligatorio | Conexión sin TLS con `TLSRequired on` | Rechazo exigiendo `AUTH TLS` | `FTP_CODE:550` (sin TLS); con `--ssl-reqd` conecta con **TLSv1.3** |
| P7 · Pasivo (`PASV`) | `curl --ssl-reqd -k --disable-epsv` | `227` con puerto en `50000-50100` | `227 Entering Passive Mode (172,26,24,226,195,117)` → puerto `50037` |
| P7 · Activo con firewall cliente | `curl --ftp-port -` con `cliente-drop-in.nft` | Timeout / `425 Can't open data connection` | `[PENDIENTE CAPTURA EN CLIENTE]` |

### Problemas resueltos

| Problema | Causa | Solución |
| --- | --- | --- |
| Login rechazado con usuarios LDAP | `RequireValidShell` activo por defecto bloquea `/usr/sbin/nologin`. | Añadir `RequireValidShell off` en `10-base.conf`. |
| Error `425` en modo pasivo tras activar `nftables` | El rango `PassivePorts` no estaba abierto en el cortafuegos. | Alinear `PassivePorts 50000 50100` con `tcp dport 50000-50100 accept` en `ftp-server.nft`. |
| `CreateHome` falla o permisos incorrectos | `/srv/ftp/usuarios` sin permisos adecuados o `DefaultRoot` mal ubicado. | `DefaultRoot /srv/ftp` y `CreateHome on 750 dirmode 750`. |

---

## Capturas de verificación (`img/2/`)

1. **FileZilla con FTP explícito sobre TLS (`P8`):**
   ![FileZilla FTPES](img/2/t2_01_filezilla_ftpes.png)
2. **Wireshark — FTP plano (`P6.3`):**
   ![Wireshark FTP plano](img/2/t2_02_wireshark_ftp_plano.png)
3. **Wireshark — FTPES cifrado con TLSv1.3 (`P6.3`):**
   ![Wireshark FTPES](img/2/t2_03_wireshark_ftpes.png)
4. **Cortafuegos en cliente — bloqueo del modo activo `PORT` (`P7.3`):**
   ![Fallo modo activo con nftables](img/2/t2_04_nftables_modo_activo.png)
5. **Cuota dura de 100 MB para `ftpalumnos` y `TransferRate` 500 KB/s (`P5`):**
   ![Cuota 100 MB](img/2/t2_05_cuota_100mb.png)
