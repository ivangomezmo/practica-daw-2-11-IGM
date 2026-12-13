# practica-daw-2-11-IGM

## ¿De qué trata?

En esta práctica he instalado WordPress en un servidor de AWS con Ubuntu. También he configurado HTTPS, he protegido algunos accesos y he probado las copias de seguridad.

## Preparación

He creado una instancia EC2 con Ubuntu Server 24.04 y le he asignado una IP elástica. En el grupo de seguridad he abierto los puertos necesarios para SSH, HTTP y HTTPS.

## Instalación

He utilizado los scripts del repositorio para instalar Apache, PHP y MySQL, configurar HTTPS e instalar WordPress en `/var/www/html`.

La instalación de WordPress se ha terminado desde el navegador. Después he accedido al escritorio y he creado una publicación.

## Seguridad

He configurado HTTPS con un certificado autofirmado. Por eso el navegador muestra un aviso de seguridad al entrar en la página.

También he añadido reglas en los archivos `.htaccess` para proteger archivos de WordPress y limitar el acceso al panel de administración a mi IP pública. He comprobado que el acceso a `wp-config.php` devuelve el error 403 y que el inicio de sesión queda bloqueado desde otra IP.

## Copias de seguridad

He utilizado los siguientes scripts:

- `backup_wordpress.sh`: crea una copia de seguridad de los archivos y de la base de datos.
- `restore_wordpress.sh`: permite recuperar una copia anterior.

He realizado una copia de seguridad y después he comprobado que se podía restaurar correctamente.

## Scripts utilizados

- `install_lamp.sh`: instala Apache, PHP y MySQL.
- `setup_https.sh`: configura HTTPS.
- `deploy_wordpress_root_directory.sh`: instala WordPress en la carpeta raíz.
- `deploy_wordpress_own_directory.sh`: permite instalar WordPress en una carpeta propia.
- `backup_wordpress.sh`: crea una copia de seguridad.
- `restore_wordpress.sh`: restaura una copia de seguridad.

## Evidencias

Las capturas de la práctica se encuentran en la carpeta `evidencias/`.

## Archivos del proyecto

El repositorio incluye los scripts, los archivos de configuración y la documentación necesarios para realizar la instalación. El archivo `.env` no se incluye porque contiene datos privados.
