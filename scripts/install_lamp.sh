
#!/bin/bash

# ==================================================
# Instalación del entorno LAMP para WordPress
# Ubuntu Server 24.04 LTS
# ==================================================

set -e

echo "=========================================="
echo " INICIANDO INSTALACIÓN DEL SERVIDOR LAMP"
echo "=========================================="

# Comprobar que el usuario es root
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Ejecuta este script con sudo."
    exit 1
fi

# Actualizar los paquetes del sistema
echo "[1/5] Actualizando paquetes..."

export DEBIAN_FRONTEND=noninteractive

apt update
apt upgrade -y

# Instalar Apache, MySQL y PHP
echo "[2/5] Instalando Apache, MySQL y PHP..."

apt install -y \
    apache2 \
    mysql-server \
    php \
    php-cli \
    libapache2-mod-php \
    php-mysql \
    php-curl \
    php-gd \
    php-mbstring \
    php-xml \
    php-soap \
    php-intl \
    php-zip \
    php-bcmath \
    php-opcache \
    unzip \
    curl \
    wget

# Activar Apache y MySQL
echo "[3/5] Activando servicios..."

systemctl enable apache2
systemctl enable mysql

systemctl start apache2
systemctl start mysql

# Activar módulos de Apache
echo "[4/5] Activando módulos de Apache..."

a2enmod rewrite
a2enmod ssl
a2enmod headers

# Permitir que Apache interprete archivos .htaccess
echo "[5/5] Configurando Apache..."

cat > /etc/apache2/conf-available/wordpress.conf <<'EOF'
<Directory /var/www/html>
    Options FollowSymLinks
    AllowOverride All
    Require all granted
</Directory>
EOF

a2enconf wordpress

# Comprobar la configuración de Apache
apache2ctl configtest

# Reiniciar Apache
systemctl restart apache2

echo "=========================================="
echo " INSTALACIÓN LAMP COMPLETADA"
echo "=========================================="

echo "Versiones instaladas:"
apache2 -v
php -v
mysql --version

echo "Apache, MySQL y PHP están instalados."
