
#!/bin/bash

# ==================================================
# Réplica de WordPress entre dos instancias EC2
# Transferencia segura mediante SSH y SCP
# ==================================================

set -e

echo "=========================================="
echo " REPLICANDO COPIA DE WORDPRESS"
echo "=========================================="

# Comprobar permisos de administrador
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Ejecuta este script con sudo."
    exit 1
fi

# Comprobar argumentos
if [ "$#" -ne 3 ]; then
    echo "Uso: sudo bash replicate_to_remote.sh RUTA_COPIA USUARIO IP_DESTINO"
    exit 1
fi

BACKUP_DIR="$1"
REMOTE_USER="$2"
REMOTE_HOST="$3"
REMOTE_DIR="/tmp/wordpress_backup"

# Comprobar que existe la copia local
if [ ! -d "$BACKUP_DIR" ]; then
    echo "ERROR: No existe el directorio de la copia."
    exit 1
fi

# Comprobar los archivos necesarios
for FILE in wordpress.sql wp-content.tar.gz origen.env origen_path.txt SHA256SUMS; do
    if [ ! -f "$BACKUP_DIR/$FILE" ]; then
        echo "ERROR: Falta el archivo $FILE."
        exit 1
    fi
done

echo "[1/4] Comprobando integridad de la copia local..."

(
    cd "$BACKUP_DIR"
    sha256sum -c SHA256SUMS
)

echo "[2/4] Preparando carpeta segura en destino..."

ssh "$REMOTE_USER@$REMOTE_HOST" \
    "sudo mkdir -p '$REMOTE_DIR' && sudo chown '$REMOTE_USER':'$REMOTE_USER' '$REMOTE_DIR' && sudo chmod 700 '$REMOTE_DIR'"

echo "[3/4] Enviando archivos al servidor remoto..."

scp \
    "$BACKUP_DIR/wordpress.sql" \
    "$BACKUP_DIR/wp-content.tar.gz" \
    "$BACKUP_DIR/origen.env" \
    "$BACKUP_DIR/origen_path.txt" \
    "$BACKUP_DIR/SHA256SUMS" \
    "$REMOTE_USER@$REMOTE_HOST:$REMOTE_DIR/"

echo "[4/4] Protegiendo y verificando los archivos remotos..."

ssh "$REMOTE_USER@$REMOTE_HOST" \
    "chmod 600 '$REMOTE_DIR/origen.env' '$REMOTE_DIR/SHA256SUMS' && chmod 600 '$REMOTE_DIR/wordpress.sql' '$REMOTE_DIR/wp-content.tar.gz' '$REMOTE_DIR/origen_path.txt' && cd '$REMOTE_DIR' && sha256sum -c SHA256SUMS"

echo "=========================================="
echo " RÉPLICA COMPLETADA"
echo "=========================================="
echo "Copia enviada a: $REMOTE_HOST:$REMOTE_DIR"
echo "La integridad de los archivos ha sido verificada."
echo "Ejecuta restore_wordpress.sh en el servidor de destino para restaurarla."
