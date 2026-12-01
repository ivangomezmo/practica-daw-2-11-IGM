
#!/bin/bash

# ==================================================
# Despliegue de WordPress en directorio propio
# Ubuntu Server 24.04 LTS
# Ruta: /var/www/html/wordpress
# ==================================================

set -e

echo "=========================================="
echo " INSTALANDO WORDPRESS EN /wordpress"
echo "=========================================="

# Comprobar permisos de administrador
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Ejecuta este script con sudo."
    exit 1
fi

# Localizar y cargar el archivo .env
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"

if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: No existe scripts/.env"
    exit 1
fi

source "$ENV_FILE"

# Comprobar variables obligatorias
: "${WORDPRESS_DB_NAME:?Falta WORDPRESS_DB_NAME}"
: "${WORDPRESS_DB_USER:?Falta WORDPRESS_DB_USER}"
: "${WORDPRESS_DB_PASSWORD:?Falta WORDPRESS_DB_PASSWORD}"
: "${WORDPRESS_DB_HOST:?Falta WORDPRESS_DB_HOST}"

# Validar contraseña para evitar problemas con SQL
if [[ ! "$WORDPRESS_DB_PASSWORD" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "ERROR: La contraseña debe usar letras, números, punto, guion o guion bajo."
    exit 1
fi

# Comprobar la ruta de instalación
WP_DIR="${WORDPRESS_ROOT:-/var/www/html/wordpress}"

if [ "$WP_DIR" != "/var/www/html/wordpress" ]; then
    echo "ERROR: Este script requiere WORDPRESS_ROOT=/var/www/html/wordpress"
    exit 1
fi

echo "[1/5] Creando base de datos y usuario..."

mysql <<SQL
CREATE DATABASE IF NOT EXISTS \`$WORDPRESS_DB_NAME\`
CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS '$WORDPRESS_DB_USER'@'localhost'
IDENTIFIED BY '$WORDPRESS_DB_PASSWORD';

GRANT ALL PRIVILEGES ON \`$WORDPRESS_DB_NAME\`.*
TO '$WORDPRESS_DB_USER'@'localhost';

FLUSH PRIVILEGES;
SQL

echo "[2/5] Descargando WordPress..."

TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

curl -fsSL https://wordpress.org/latest.tar.gz \
    -o "$TEMP_DIR/wordpress.tar.gz"

tar -xzf "$TEMP_DIR/wordpress.tar.gz" -C "$TEMP_DIR"

echo "[3/5] Copiando archivos..."

mkdir -p "$WP_DIR"

cp -an "$TEMP_DIR/wordpress/." "$WP_DIR/"

echo "[4/5] Configurando wp-config.php..."

cd "$WP_DIR"

if [ ! -f wp-config.php ]; then
    cp wp-config-sample.php wp-config.php

    sed -i "s/database_name_here/$WORDPRESS_DB_NAME/" wp-config.php
    sed -i "s/username_here/$WORDPRESS_DB_USER/" wp-config.php
    sed -i "s/password_here/$WORDPRESS_DB_PASSWORD/" wp-config.php
    sed -i "s/localhost/$WORDPRESS_DB_HOST/" wp-config.php

    # Generar claves de seguridad de WordPress
    SALT="$(curl -fsSL https://api.wordpress.org/secret-key/1.1/salt/)"

    if [ -z "$SALT" ]; then
        echo "ERROR: No se pudieron obtener las claves de seguridad."
        exit 1
    fi

    export SALT

    php -r '
    $file = "wp-config.php";
    $content = file_get_contents($file);
    $salt = getenv("SALT");
    $pattern = "~define\\(\\s*\\x27AUTH_KEY\\x27.*?define\\(\\s*\\x27NONCE_SALT\\x27.*?\\);~s";
    $content = preg_replace($pattern, $salt, $content);
    file_put_contents($file, $content);
    '
else
    echo "wp-config.php ya existe. Se conserva la configuración actual."
fi

echo "[5/5] Configurando permisos..."

chown -R www-data:www-data "$WP_DIR"

find "$WP_DIR" -type d -exec chmod 755 {} \;
find "$WP_DIR" -type f -exec chmod 644 {} \;

chmod 640 "$WP_DIR/wp-config.php"

echo "=========================================="
echo " WORDPRESS INSTALADO CORRECTAMENTE"
echo "=========================================="
echo "Accede a https://TU_ELASTIC_IP/wordpress"
echo "para completar la instalación."
