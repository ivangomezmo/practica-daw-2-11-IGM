
#!/bin/bash

# ==================================================
# Configuración HTTPS para Apache
# Ubuntu Server 24.04 LTS
# ==================================================

set -e

echo "=========================================="
echo " CONFIGURANDO HTTPS"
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
    echo "Crea el archivo a partir de .env.example."
    exit 1
fi

source "$ENV_FILE"

# Comprobar la Elastic IP
: "${SERVER_NAME:?Falta SERVER_NAME en scripts/.env}"

if [[ ! "$SERVER_NAME" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    echo "ERROR: SERVER_NAME debe contener una dirección IPv4."
    exit 1
fi

# Determinar la ruta de WordPress
WP_ROOT="${WORDPRESS_ROOT:-/var/www/html}"

case "$WP_ROOT" in
    /var/www/html|/var/www/html/wordpress)
        ;;
    *)
        echo "ERROR: WORDPRESS_ROOT debe ser /var/www/html o /var/www/html/wordpress."
        exit 1
        ;;
esac

# Datos de la organización
CERT_ORGANIZATION="${CERT_ORGANIZATION:-DAW}"

echo "[1/4] Generando certificado SSL..."

openssl req -x509 -nodes -days 365 \
    -newkey rsa:2048 \
    -keyout /etc/ssl/private/wordpress.key \
    -out /etc/ssl/certs/wordpress.crt \
    -subj "/O=$CERT_ORGANIZATION/CN=$SERVER_NAME" \
    -addext "subjectAltName=IP:$SERVER_NAME"

chmod 600 /etc/ssl/private/wordpress.key

echo "[2/4] Activando módulos de Apache..."

a2enmod ssl
a2enmod rewrite
a2enmod headers

echo "[3/4] Instalando configuración HTTPS..."

# Copiar configuración base
cp "$SCRIPT_DIR/../conf/default-ssl.conf" \
    /etc/apache2/sites-available/default-ssl.conf

# Sustituir Elastic IP y ruta de WordPress
sed -i "s|TU_ELASTIC_IP|$SERVER_NAME|g" \
    /etc/apache2/sites-available/default-ssl.conf

sed -i "s|/var/www/html|$WP_ROOT|g" \
    /etc/apache2/sites-available/default-ssl.conf

# Activar sitio HTTPS
a2ensite default-ssl

echo "[4/4] Comprobando configuración de Apache..."

apache2ctl configtest

systemctl reload apache2

echo "=========================================="
echo " HTTPS CONFIGURADO CORRECTAMENTE"
echo "=========================================="
echo "Dirección: https://$SERVER_NAME"
echo "Directorio WordPress: $WP_ROOT"
echo "Certificado autofirmado instalado."
