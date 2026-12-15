# 1. Introducción y arquitectura

## 1.1 Objetivo del proyecto

Este repositorio recoge el diseño, configuración, scripts de despliegue y memorias de las prácticas del **RA4 de Servicios de Red e Internet (SRI)**:

- **Tarea 1 (`rclone-drive-dropbox`):** gestión de dos almacenamientos en la nube (**Google Drive** y **Dropbox**) desde línea de comandos, sincronización segura (`copy`, `sync`, `bisync`), limitación de ancho de banda y transferencias, cifrado en el cliente (`crypt`), publicación web/WebDAV/HTTPS para navegador y automatización periódica con `systemd`.
- **Tarea 2 (`proftpd-ldap`):** despliegue de un servidor **ProFTPD** con usuarios y grupos virtuales en **OpenLDAP** (`dc=asir,dc=lan`), permisos diferenciados por grupo (`ftpprofes` y `ftpalumnos`), acceso anónimo restringido, cuotas duras de 100 MB, límites de velocidad y `mod_ban`, cifrado **FTPES** (TLS 1.2/1.3) con certificado firmado por la **CA del RA3**, control de modo activo/pasivo con `nftables` y análisis del protocolo FTP.

## 1.2 Máquinas, criterios y flujo de red

| Tarea | Criterios | Máquinas implicadas |
| --- | --- | --- |
| **T1 · `rclone-drive-dropbox`** | `e, g, h, i` | `cliente` (salida a Internet por adaptador NAT) |
| **T2 · `proftpd-ldap`** | `a, b, c, d, e, f, g, i` | `ftp`, `ldap`, `ca`, `cliente` |

```text
[T1] cliente (NAT -> Internet)
       └── rclone -> Google Drive (gdrive:) & Dropbox (dropbox: / seguro:)
       └── rclone serve (HTTP / WebDAV / HTTPS CA RA3) -> Navegador

[T2] cliente ──(TCP 21 control + 50000-50100 pasivo / TLS 1.2-1.3)──▶ ftp.asir.lan (ProFTPD + nftables)
                                                                            │
                                                                    (TCP 389 LDAP)
                                                                            ▼
                                                                     ldap.asir.lan (slapd dc=asir,dc=lan)
     ca.asir.lan (CA del RA3) ──firma certificado SAN──▶ ftp.asir.lan
```

## 1.3 Puertos y servicios

| Máquina | Servicio | Puerto / Protocolo | Función principal |
| --- | --- | --- | --- |
| `ldap` | `slapd` | `389/TCP` | Directorio `dc=asir,dc=lan` (`usuarios`, `grupos`). |
| `ftp` | `proftpd` | `21/TCP`, `50000-50100/TCP` | Canal de control FTP/FTPES y rango de datos pasivo. |
| `ftp` | `nftables` | Hook `input` | Política `drop` por defecto, abre `22`, `21` y `50000-50100`. |
| `cliente` | `rclone` | Salida `443/TCP`, local `8080`/`8081`/`8443` | Sincronización en la nube y publicación `serve` / `rcd`. |
