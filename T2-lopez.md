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
[PEGAR AQUÍ SALIDAS DE: ldapsearch desde ftp, proftpd -t, systemctl status proftpd, login LDAP y getent passwd alumno1 vacío]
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
[PEGAR AQUÍ SALIDAS DE: SITE QUOTA, error 552, medición TransferRate con curl/lftp y /var/log/proftpd/ban.log]
```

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
- **Para Excelente (`nc` en FTP plano):** conexión manual al puerto `21` (`USER`, `PASS`, `PASV`, `LIST`) y apertura manual del puerto de datos devuelto por `227` en una segunda terminal con `nc`.
- **Esquema de sesión completa y tabla de ≥6 órdenes:** documentados en [`puntos/07_t2_clientes_operacion_protocolo.md`](puntos/07_t2_clientes_operacion_protocolo.md).
- **Por qué 2 conexiones y 1 nueva por transferencia:** separación de señalización y flujo de datos; en *stream mode* el fin de fichero (`EOF`) se señala cerrando la conexión TCP de datos (`FIN`).
- **Para Excelente (`TYPE A` vs `TYPE I` y FTPES vs SFTP):** `TYPE A` altera `0x0A` → `0x0D 0x0A` y corrompe binarios (`.zip`/`.png`/ELF); **FTPES** se integra nativamente con ProFTPD (`mod_ldap`, `mod_quotatab`, anónimo), mientras que **SFTP** simplifica enormemente el cortafuegos al usar un único puerto `22/TCP`.

---

## Memoria (`i`): Tabla de pruebas y problemas resueltos

### Tabla de pruebas

| Requisito | Orden | Salida esperada | Salida obtenida |
| --- | --- | --- | --- |
| P1 · LDAP remoto | `ldapsearch -x -H ldap://ldap.asir.lan -b dc=asir,dc=lan` | Listado de OUs, grupos y 4 usuarios | `[PENDIENTE]` |
| P2 · Usuario virtual | `getent passwd alumno1` (en `ftp`) | Vacío (código 2) | `[PENDIENTE]` |
| P3 · Subir a `comun` (`alumno1`) | `curl --ssl-reqd -k -T f.txt -u alumno1:*** ftp://ftp.asir.lan/comun/` | `550 Permission denied` | `[PENDIENTE]` |
| P3 · Subir a `entregas` (`alumno1`) | `curl --ssl-reqd -k -T f.txt -u alumno1:*** ftp://ftp.asir.lan/entregas/` | `226 Transfer complete` | `[PENDIENTE]` |
| P3 · Listar `entregas` (`alumno1`) | `curl --ssl-reqd -k -u alumno1:*** ftp://ftp.asir.lan/entregas/` | `550` denegado | `[PENDIENTE]` |
| P4 · Anónimo `pub` / `incoming` | `STOR` en `pub` y `LIST` en `incoming` | `550` en ambos; `STOR` en `incoming` OK | `[PENDIENTE]` |
| P5 · Cuota 100 MB | Subida >100 MB con `alumno1` | `552 Exceeded storage allocation` | `[PENDIENTE]` |
| P5 · `mod_ban` | >3 fallos de login repetidos | IP bloqueada en `ban.log` | `[PENDIENTE]` |
| P6 · FTPES obligatorio | Conexión sin TLS con `TLSRequired on` | Rechazo exigiendo `AUTH TLS` | `[PENDIENTE]` |
| P7 · Activo con firewall cliente | `curl --ftp-port -` con `cliente-drop-in.nft` | Timeout / `425 Can't open data connection` | `[PENDIENTE]` |

### Problemas resueltos

| Problema | Causa | Solución |
| --- | --- | --- |
| Login rechazado con usuarios LDAP | `RequireValidShell` activo por defecto bloquea `/usr/sbin/nologin`. | Añadir `RequireValidShell off` en `10-base.conf`. |
| Error `425` en modo pasivo tras activar `nftables` | El rango `PassivePorts` no estaba abierto en el cortafuegos. | Alinear `PassivePorts 50000 50100` con `tcp dport 50000-50100 accept` en `ftp-server.nft`. |
| `CreateHome` falla o permisos incorrectos | `/srv/ftp/usuarios` sin permisos adecuados o `DefaultRoot` mal ubicado. | `DefaultRoot /srv/ftp` y `CreateHome on 750 dirmode 750`. |
