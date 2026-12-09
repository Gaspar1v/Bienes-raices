# Despliegue

## Requisitos del servidor

| Componente | Versión | Uso |
|---|---|---|
| JDK | 17 o superior | Ejecuta la aplicación |
| Servidor de aplicaciones | Tomcat 10.1, GlassFish 7 o Jetty 12 | Contenedor Jakarta EE 10 (Servlets 6) |
| MySQL | 8.0 | Base de datos `bienes_raices` |
| Maven | 3.9 | Compila, prueba y empaqueta |

## 1. Base de datos

```bash
mysql -u root -p < sql/01_crear_bd_mysql.sql
mysql -u root -p bienes_raices < src/main/resources/db/schema.sql
mysql -u root -p bienes_raices < src/main/resources/db/datos.sql
mysql -u root -p < sql/02_usuario_respaldo.sql
```

Cambie las claves de ejemplo de `br_app` y `br_respaldo` antes de usar los scripts en producción.

## 2. Variables de entorno

| Variable | Ejemplo | Descripción |
|---|---|---|
| `BR_DB_URL` | `jdbc:mysql://localhost:3306/bienes_raices?useSSL=false&serverTimezone=America/Lima` | Conexión JDBC |
| `BR_DB_USER` | `br_app` | Usuario con privilegios mínimos |
| `BR_DB_PASSWORD` | (secreta) | Nunca se guarda en el repositorio |
| `BR_DB_INICIALIZAR` | `false` | En producción no se recrean las tablas |
| `BR_DB_POOL_MAX` | `10` | Conexiones máximas del pool HikariCP |
| `LOG_DIR` | `C:\bienes_raices\logs` | Carpeta de los logs |

## 3. Compilar y empaquetar

```bash
mvn clean package
```

Genera `target/inmobiliaria.war` y `target/inmobiliaria-1.2.0-entrega.zip`. Si alguna prueba falla, Maven no genera el WAR.

## 4. Desplegar

- **Tomcat 10.1:** copie `inmobiliaria.war` en `webapps/` y reinicie el servicio.
- **GlassFish 7:** `asadmin deploy --contextroot inmobiliaria target/inmobiliaria.war`.
- **Jetty 12 desde Maven:** `mvn jetty:run-war`.

Abra `http://servidor:8080/inmobiliaria` y compruebe `http://servidor:8080/inmobiliaria/salud`, que debe responder `{"estado":"UP", ...}`.

## 5. Endurecimiento del servidor

Las pruebas de seguridad detectaron que el servidor informa su nombre y versión en la cabecera `Server` (por ejemplo, `Jetty(12.0.16)`). Para ocultarla:

- **Tomcat 10.1:** no defina el atributo `server` en el `<Connector>` (así Tomcat no envía la cabecera `Server`) y desactive las páginas de error con versión con `<Valve className="org.apache.catalina.valves.ErrorReportValve" showReport="false" showServerInfo="false"/>`.
- **Tomcat 10.1 (aplicaciones por defecto):** elimine `webapps/ROOT`, `docs`, `examples`, `manager` y `host-manager`, y agregue `<Valve className="org.apache.catalina.valves.rewrite.RewriteValve"/>` en el `<Host>` con `conf/Catalina/localhost/rewrite.config`: `RewriteRule ^/(?!inmobiliaria(/|$)).* /inmobiliaria/ [R=302,L]`. Así toda ruta fuera del portal se redirige a él y recibe sus cabeceras de seguridad (observación de OWASP ZAP).
- **Jetty 12:** inicie con `jetty.httpConfig.sendServerVersion=false`.
- **GlassFish 7:** `asadmin set configs.config.server-config.network-config.protocols.protocol.http-listener-1.http.server-header=false`.

## 6. Lista de verificación

1. `mvn test` sin fallos.
2. Variables de entorno definidas y `BR_DB_INICIALIZAR=false`.
3. HTTPS activo en el servidor o en el proxy y cookie `Secure`.
4. `/salud` responde 200.
5. Cabecera `Server` oculta.
6. Tareas de monitoreo y respaldo programadas (ver `MONITOREO.md` y `MANTENIMIENTO.md`).
7. `/monitoring` (JavaMelody) solo accesible para el rol Administrador.
