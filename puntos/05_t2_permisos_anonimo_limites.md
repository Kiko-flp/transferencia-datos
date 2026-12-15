# 5. Tarea 2 (P3–P5): Permisos por grupo, acceso anónimo y límites

## 5.1 P3. Permisos por grupo (`c`)

La estructura bajo `/srv/ftp` ([`30-permisos.conf`](../config/proftpd/conf.d/30-permisos.conf)) combina permisos Unix y directivas `<Limit>` de ProFTPD:

| Directorio | `ftpprofes` (`5001`) | `ftpalumnos` (`5002`) | `anonymous` (`ftp`) |
| --- | --- | --- | --- |
| `/srv/ftp/usuarios/<propio>` | Lectura, escritura, listado | Lectura, escritura, listado | Sin acceso (`DefaultRoot /srv/ftp/pub`) |
| `/srv/ftp/usuarios/<otro>` | Denegado (Unix `750` por UID) | Denegado (Unix `750` por UID) | Sin acceso |
| `/srv/ftp/comun` | Lectura y escritura (`READ`, `WRITE`) | Solo lectura (`READ`; `STOR` → `550`) | Sin acceso |
| `/srv/ftp/entregas` | Completo (`READ`, `DIRS`, `WRITE`) | Solo subida (`STOR`/`APPE`); `LIST`/`READ` → `550` | Sin acceso |

### Pruebas clave (esperado `550` vs éxito)
```bash
# 1. Subir a /comun: alumno1 -> 550 Permission denied | profe1 -> 226 Transfer complete
# 2. Subir a /entregas: alumno1 -> 226 Transfer complete | listar /entregas: alumno1 -> 550
# 3. Entrar en /usuarios/profe1 como alumno1 -> 550 Permission denied (permisos Unix 750)
```

---

## 5.2 P4. Acceso anónimo (`d`)

Configurado en [`40-anonimo.conf`](../config/proftpd/conf.d/40-anonimo.conf) con `<Anonymous /srv/ftp/pub>`:
- **Descarga en `/pub` (`bienvenida.txt`):** `226 Transfer complete` (éxito).
- **Subida (`STOR`) en `/pub`:** `550 Permission denied` (bloqueado por `<Limit WRITE>`).
- **Subida (`STOR`) en `/pub/incoming`:** `226 Transfer complete` (éxito).
- **Listado (`ls` / `LIST`) en `/pub/incoming`:** `550` / denegado por `<Limit READ DIRS>`.

---

## 5.3 P5. Límites (`e`)

Configurado en [`50-limites-cuotas.conf`](../config/proftpd/conf.d/50-limites-cuotas.conf):

### 1. Cuota dura de 100 MB para `ftpalumnos` (`mod_quotatab`)
Tablas inicializadas con `ftpquota` (`--bytes-upload=104857600`, `--limit-type=hard`).
- Consultar cuota desde el cliente: `QUOTE SITE QUOTA` (en `lftp`: `quote site quota`).
- Al superar los 100 MB al subir un fichero: el servidor aborta con código **`552 Requested file action aborted. Exceeded storage allocation`**.

### 2. `TransferRate` diferenciado
| Rol | Directiva | Velocidad máxima |
| --- | --- | --- |
| Anónimo (`ftp`) | `TransferRate RETR,STOR 100 user ftp` | `100 KB/s` |
| Alumnos (`ftpalumnos`) | `TransferRate RETR,STOR 500 group ftpalumnos` | `500 KB/s` |
| Profesores (`ftpprofes`) | `TransferRate RETR,STOR 5000 group ftpprofes` | `5000 KB/s` (~5 MB/s) |

Medición real desde `cliente` con `curl`:
```bash
curl -o /dev/null --ssl-reqd -k -u "alumno1:***" ftp://ftp.asir.lan/comun/archivo_50M.bin
```

### 3. `MaxClientsPerHost`, `MaxLoginAttempts` y `mod_ban`
- `MaxClientsPerHost 3`
- `MaxLoginAttempts 3`
- `BanOnEvent MaxLoginAttempts 2/00:05:00 00:10:00` → tras fallar 3 intentos dos veces en 5 min, la IP queda bloqueada 10 min y se registra en `/var/log/proftpd/ban.log`.
