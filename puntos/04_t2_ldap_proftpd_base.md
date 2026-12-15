# 4. Tarea 2 (P1–P2): Directorio LDAP y ProFTPD base

## 4.1 P1. Directorio LDAP (`c`)

En la máquina **`ldap`** (`ldap.asir.lan`) se despliega `slapd` con base **`dc=asir,dc=lan`**, dos unidades organizativas (`ou=usuarios` y `ou=grupos`) y los grupos/usuarios definidos en [`config/ldap/base.ldif`](../config/ldap/base.ldif):

- **Grupos:**
  - `ftpprofes` (`gidNumber: 5001`): `profe1`, `profe2`.
  - `ftpalumnos` (`gidNumber: 5002`): `alumno1`, `alumno2`.
- **Usuarios:** `objectClass: posixAccount`, `loginShell: /usr/sbin/nologin` y `userPassword` cifrada con `{SSHA}` generado por `slappasswd`.

Despliegue automatizado con [`scripts/t2_01_setup_ldap.sh`](../scripts/t2_01_setup_ldap.sh):
```bash
sudo ./scripts/t2_01_setup_ldap.sh
```

**Evidencia desde la máquina `ftp`:**
```bash
ldapsearch -x -H ldap://ldap.asir.lan -b dc=asir,dc=lan
```

---

## 4.2 P2. Instalación y configuración base (`b`)

### 1. Paquetes y DNS
En **`ftp`** se instalan `proftpd-core`, `proftpd-mod-ldap` y `proftpd-mod-crypto`. El servidor DNS de la red (o `/etc/hosts` en entorno aislado) resuelve `ftp.asir.lan` y `ldap.asir.lan`.

### 2. Configuración en `/etc/proftpd/conf.d/`
- [`10-base.conf`](../config/proftpd/conf.d/10-base.conf): `ServerIdent on "Servidor FTP ASIR - RA4"`, `DefaultRoot /srv/ftp`, `RequireValidShell off`, `CreateHome on 750 dirmode 750`, `PassivePorts 50000 50100`.
- [`20-ldap.conf`](../config/proftpd/conf.d/20-ldap.conf): `AuthOrder mod_ldap.c`, `LDAPServer ldap://ldap.asir.lan:389`, `LDAPAuthBinds on`, `LDAPUsers "ou=usuarios,dc=asir,dc=lan" "(uid=%u)"` y `LDAPGroups "ou=grupos,dc=asir,dc=lan" "(cn=%v)" "(memberUid=%v)"`.

### 3. Evidencias de P2
```bash
sudo proftpd -t
sudo systemctl status proftpd --no-pager
# Comprobar que el usuario NO existe en /etc/passwd ni NSS local:
getent passwd alumno1
# (Debe devolver salida vacía y código de retorno 2)
```
Al iniciar sesión por primera vez con `alumno1`, `CreateHome` crea automáticamente `/srv/ftp/usuarios/alumno1` con UID `10003` y GID `5002`.
