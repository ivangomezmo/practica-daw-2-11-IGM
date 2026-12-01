
#!/bin/bash

# ==================================================
# Restauración de una copia de seguridad de WordPress
# Ubuntu Server 24.04 LTS
# ==================================================

set -e

echo "=========================================="
echo " RESTAURANDO COPIA DE WORDPRESS"
echo "=========================================="

# Comprobar permisos de administrador
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Ejecuta este script con sudo."
    exit 1
fi

# Comprobar argumento
if [ -z "$1" ]; then
    echo "Uso: sudo bash restore_wordpress.sh RUTA_COPIA"
    exit 1
fi

BACKUP_DIR="$1"

if [ ! -d "$BACKUP_DIR" ]; then
    echo "ERROR: No existe el directorio de la copia."
    exit 1
fi

# Localizar y cargar la configuración de DESTINO
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"

if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: No existe scripts/.env en el servidor de destino."
    exit 1
fi

source "$ENV_FILE"

# Comprobar variables obligatorias del destino
: "${WORDPRESS_DB_NAME:?Falta WORDPRESS_DB_NAME}"
: "${WORDPRESS_DB_USER:?Falta WORDPRESS_DB_USER}"
: "${WORDPRESS_DB_PASSWORD:?Falta WORDPRESS_DB_PASSWORD}"
: "${WORDPRESS_DB_HOST:?Falta WORDPRESS_DB_HOST}"

# Determinar la ruta de destino
WP_ROOT="${WORDPRESS_ROOT:-/var/www/html}"

case "$WP_ROOT" in
    /var/www/html|/var/www/html/wordpress)
        ;;
    *)
        echo "ERROR: WORDPRESS_ROOT debe ser /var/www/html o /var/www/html/wordpress."
        exit 1
        ;;
esac

# Comprobar los archivos de la copia
cd "$BACKUP_DIR"

for FILE in wordpress.sql wp-content.tar.gz origen.env origen_path.txt SHA256SUMS; do
    if [ ! -f "$FILE" ]; then
        echo "ERROR: Falta el archivo $FILE."
        exit 1
    fi
done

echo "[1/5] Comprobando integridad de la copia..."

sha256sum -c SHA256SUMS

echo "[2/5] Comprobando instalación de WordPress en destino..."

if [ ! -f "$WP_ROOT/wp-config.php" ]; then
    echo "ERROR: WordPress no está instalado en el destino."
    echo "Ejecuta primero el script de despliegue correspondiente."
    exit 1
fi

if [ ! -d "$WP_ROOT/wp-content" ]; then
    echo "ERROR: No existe wp-content en el destino."
    exit 1
fi

echo "[3/5] Comprobando conexión con MySQL..."

mysqladmin ping --silent

echo "[4/5] Restaurando base de datos..."

mysql -e "CREATE DATABASE IF NOT EXISTS \`$WORDPRESS_DB_NAME\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

mysql "$WORDPRESS_DB_NAME" < "$BACKUP_DIR/wordpress.sql"

echo "[5/5] Restaurando archivos de WordPress..."

tar -xzf "$BACKUP_DIR/wp-content.tar.gz" -C "$WP_ROOT"

# Establecer permisos
chown -R www-data:www-data "$WP_ROOT"

find "$WP_ROOT" -type d -exec chmod 755 {} \;
find "$WP_ROOT" -type f -exec chmod 644 {} \;

chmod 640 "$WP_ROOT/wp-config.php"

echo "=========================================="
echo " RESTAURACIÓN COMPLETADA"
echo "=========================================="
echo "Ubicación: $WP_ROOT"
echo "Base de datos: $WORDPRESS_DB_NAME"
echo "La configuración del destino se ha conservado."
