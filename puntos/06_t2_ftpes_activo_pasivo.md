# 6. Tarea 2 (P6–P7): FTPES (TLS) y modos activo/pasivo

## 6.1 P6. FTPES (`b`)

### 1. Certificado SAN para `ftp.asir.lan` firmado por la CA del RA3
El script [`scripts/t2_03_certificado_ftpes.sh`](../scripts/t2_03_certificado_ftpes.sh) genera la clave privada y firma el certificado X.509 con extensión `subjectAltName` (`DNS:ftp.asir.lan`, `DNS:ftp`) usando la CA del RA3 (`/etc/ssl/ca-ra3/`).

### 2. Configuración `mod_tls`
En [`60-tls.conf`](../config/proftpd/conf.d/60-tls.conf):
- `TLSEngine on`
- `TLSProtocol TLSv1.2 TLSv1.3`
- `TLSRequired on` (obliga a usar `AUTH TLS` antes de autenticar y `PROT P` para cifrar el canal de datos).

### 3. Captura en Wireshark: FTP plano vs FTPES
- **Antes de activar `60-tls.conf` (FTP plano):** en el flujo TCP del puerto `21` (`Follow -> TCP Stream`) se ven en claro los comandos `USER profe1` y `PASS ***`, así como el listado `LIST` o el contenido transferido por el puerto de datos.
- **Con FTPES (`TLSRequired on`):** tras `AUTH TLS` y `234 Proceed with negotiation`, se negocia el *TLSv1.2/1.3 Handshake* y tanto `USER`/`PASS` como las órdenes posteriores y el canal de datos viajan como *Application Data* cifrado.

---

## 6.2 P7. Activo y pasivo (`f`)

### 1. `PassivePorts` y cortafuegos `nftables` en `ftp`
En [`10-base.conf`](../config/proftpd/conf.d/10-base.conf) se fija `PassivePorts 50000 50100` y en [`config/nftables/ftp-server.nft`](../config/nftables/ftp-server.nft) se permiten únicamente `22/tcp`, `21/tcp` y `50000-50100/tcp`.

### 2. Pruebas de modo pasivo y activo + cálculo de puerto `227`
```bash
# Modo pasivo con lftp (debug 3)
lftp -d -e "set ftp:ssl-allow true; set ssl:verify-certificate false; set ftp:passive-mode true; ls; quit" -u profe1,'***' ftp://ftp.asir.lan

# Modo activo con curl -v (--ftp-port -)
curl -v --ssl-reqd -k --ftp-port - -u "profe1:***" ftp://ftp.asir.lan/comun/
```
**Cálculo del puerto de datos en respuesta `227`:**
Ejemplo: `227 Entering Passive Mode (192,168,10,20,195,88)`
$$\text{Puerto} = (195 \times 256) + 88 = 49920 + 88 = 50008$$
El cliente abre una conexión TCP saliente hacia `192.168.10.20:50008` (dentro del rango `50000-50100` permitido en `nftables`).

### 3. Cortafuegos en `cliente` descartando conexiones entrantes
Al aplicar [`config/nftables/cliente-drop-in.nft`](../config/nftables/cliente-drop-in.nft) en `cliente`:
- **Modo pasivo (`PASV`/`EPSV`):** **funciona**, porque es el `cliente` quien inicia tanto la conexión de control (`:21`) como la conexión de datos (`:50000-50100`), y las respuestas vuelven por `ct state established,related`.
- **Modo activo (`PORT`/`EPRT`):** **falla (timeout / `425 Can't open data connection`)**, porque en modo activo el servidor `ftp` intenta abrir una nueva conexión TCP entrante hacia el puerto efímero anunciado por el cliente, y el `nftables` del cliente la descarta.
