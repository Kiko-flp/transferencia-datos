# 7. Tarea 2 (P8–P9): Clientes y modo de operación del servicio

## 7.1 P8. Clientes (`g`)

Misma secuencia de operaciones (**listar** `/comun`, **subir** fichero a `/comun` o `/entregas`, **descargar** de `/comun`) con tres clientes:

1. **`lftp`:**
   ```bash
   lftp -e "set ftp:ssl-force true; set ftp:ssl-protect-data true; set ssl:verify-certificate false; ls comun; put prueba.txt -o comun/prueba.txt; get comun/prueba.txt -o descarga.txt; quit" -u profe1,'***' ftp://ftp.asir.lan
   ```
2. **`curl`:**
   ```bash
   curl --ssl-reqd -k -u "profe1:***" ftp://ftp.asir.lan/comun/
   curl --ssl-reqd -k -T prueba.txt -u "profe1:***" ftp://ftp.asir.lan/comun/prueba.txt
   curl --ssl-reqd -k -o descarga.txt -u "profe1:***" ftp://ftp.asir.lan/comun/prueba.txt
   ```
3. **FileZilla:** protocolo **FTP**, cifrado **Requerir FTP explícito sobre TLS**, modo normal, aceptando el certificado de `ftp.asir.lan` firmado por la CA del RA3.

### Para Excelente: sesión manual con `nc` en FTP plano
Con `60-tls.conf` deshabilitado temporalmente, en dos terminales de `cliente`:
- **Terminal 1 (canal de control):**
  ```text
  $ nc ftp.asir.lan 21
  220 Servidor FTP ASIR - RA4
  USER profe1
  331 Password required for profe1
  PASS ***
  230 User profe1 logged in
  PASV
  227 Entering Passive Mode (192,168,10,20,195,90)   # 195*256 + 90 = 50010
  LIST /comun
  ```
- **Terminal 2 (canal de datos abierto manualmente antes/durante `LIST`):**
  ```bash
  nc 192.168.10.20 50010
  ```
  El listado del directorio `/comun` aparece directamente en la Terminal 2 y la Terminal 1 recibe `226 Transfer complete`.

---

## 7.2 P9. Modo de operación del servicio (`a`)

### 1. Esquema de una sesión completa (modo pasivo)
```text
CLIENTE (192.168.10.30)                                    SERVIDOR FTP (192.168.10.20)
  |--[TCP epimero :41200] ======= Control (:21) =======> |  (Abierta por CLIENTE)
  |   USER profe1 / PASS *** / TYPE I                    |
  |   PASV  -->  227 (192,168,10,20,195,88) [50008]      |
  |--[TCP epimero :41201] === Datos 1 (:50008) ========> |  LIST /comun (Abierta por CLIENTE)
  |   <-- listado de archivos + FIN --                   |  226 Transfer complete
  |   PASV  -->  227 (192,168,10,20,195,89) [50009]      |
  |--[TCP epimero :41202] === Datos 2 (:50009) ========> |  RETR fichero (Abierta por CLIENTE)
  |   <-- bytes del fichero + FIN --                     |  226 Transfer complete
  |   PASV  -->  227 (192,168,10,20,195,90) [50010]      |
  |--[TCP epimero :41203] === Datos 3 (:50010) ========> |  STOR subida.txt (Abierta por CLIENTE)
  |   -- bytes de subida.txt + FIN -->                   |  226 Transfer complete
```

### 2. Órdenes del protocolo y códigos de respuesta
| Orden cliente | Acción del usuario | Código servidor | Significado |
| --- | --- | --- | --- |
| `USER profe1` | Inicio de sesión | `331` | Usuario válido, se requiere contraseña. |
| `PASS ***` | Envío de clave | `230` | Usuario autenticado correctamente. |
| `TYPE I` | Preparar transferencia | `200` | Modo binario (*Image*) activado. |
| `PASV` / `EPSV` | Negociar canal de datos | `227` / `229` | Servidor escucha en IP/puerto pasivo indicado. |
| `LIST` | `ls` | `150` / `226` | `150` abre canal de datos; `226` transferencia completada. |
| `RETR archivo` | `get` (descarga) | `150` / `226` | Envío del fichero completado con éxito. |
| `STOR archivo` | `put` (subida) | `150` / `226` (o `550`/`552`) | Subida completada (o `550` permiso / `552` cuota). |

### 3. ¿Por qué FTP necesita dos conexiones y abre una nueva en cada transferencia?
- **Dos conexiones:** separa la **señalización** (comandos y códigos de estado en el canal de control, puerto `21`, persistente durante toda la sesión) del **flujo de datos** (listados y ficheros), permitiendo enviar comandos de control (como `ABOR`) sin esperar a que termine la transferencia de datos.
- **Una conexión nueva por transferencia:** en FTP clásico no existe un delimitador de fin de fichero dentro del flujo de datos (`EOF` en *stream mode*): el cierre de la conexión TCP (`FIN`) es precisamente lo que indica al receptor que el fichero o listado ha terminado por completo.

### 4. Para Excelente: `TYPE A` vs `TYPE I` y FTPES vs SFTP
- **`TYPE A` (ASCII) vs `TYPE I` (Image/Binario):** `TYPE A` convierte los saltos de línea entre sistemas (`LF` ↔ `CRLF`). Si se transfiere un archivo binario (por ejemplo un `.zip`, `.png`, `.pdf` o ejecutable ELF) en `TYPE A`, cada byte `0x0A` (`LF`) se transforma en `0x0D 0x0A` (`CRLF`), corrompiendo el fichero e impidiendo abrirlo o descomprimirlo. `TYPE I` transfiere byte a byte sin alteraciones.
- **¿FTPES o SFTP en este escenario?** En un entorno como este (usuarios virtuales en LDAP, acceso anónimo, cuotas por grupo y `TransferRate` complejo), **FTPES** encaja mejor si se necesita compatibilidad con ProFTPD + `mod_ldap` + `mod_quotatab` + anónimo; sin embargo, desde el punto de vista de red y cortafuegos, **SFTP** (sobre SSH, un único puerto `22/TCP`) es mucho más limpio porque evita el rango de puertos pasivos (`50000-50100`) y los problemas con NAT/firewalls.
