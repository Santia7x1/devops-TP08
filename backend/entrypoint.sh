#!/bin/bash
set -e

# Extraer variables con caídas seguras
HOST="${DB_HOST:-db}"
PORT="${DB_PORT:-5432}"
USER="${DB_USER:-postgres}"
DBNAME="${DB_NAME:-notesdb}"

echo "Iniciando chequeo de conexión hacia Postgres en ${HOST}:${PORT}..."

python3 -c "
import psycopg2
import os
import sys
import time

host = '$HOST'
port = '$PORT'
user = '$USER'
dbname = '$DBNAME'
password = os.getenv('DB_PASSWORD', 'postgres')

while True:
    try:
        # Intentamos conectar
        conn = psycopg2.connect(
            host=host,
            port=port,
            user=user,
            dbname=dbname,
            password=password,
            connect_timeout=3
        )
        conn.close()
        print('¡Conexión exitosa a PostgreSQL!')
        sys.exit(0)
    except psycopg2.OperationalError as e:
        err_msg = str(e)
        # Si el error es de autenticación, el servidor SÍ responde pero fallan las credenciales
        if 'password authentication failed' in err_msg or 'database' in err_msg and 'does not exist' in err_msg:
            print(f'\n[ERROR CRÍTICO] El servidor Postgres respondió, pero fallaron los datos de acceso.')
            print(f'Detalle del error: {err_msg}')
            sys.exit(1) # Cortamos el bucle porque nunca va a conectar con estos datos
        
        print('Postgres no responde en la red todavía, reintentando en 2s...')
        time.sleep(2)
"

echo "Postgres listo. Inicializando Base de Datos si hace falta..."
python3 -c "import app; app.init_db()" || echo "Advertencia: No se pudo correr init_db(), continuando..."

echo "Iniciando servidor de producción con Gunicorn..."
exec gunicorn --bind 0.0.0.0:5000 app:app#!/bin/bash
echo "Esperando a Postgres..."
until python3 -c "
import psycopg2, os, sys
try:
    psycopg2.connect(
        host=os.getenv('DB_HOST','db'),
        port=os.getenv('DB_PORT','5432'),
        dbname=os.getenv('DB_NAME','notesdb'),
        user=os.getenv('DB_USER','postgres'),
        password=os.getenv('DB_PASSWORD','postgres')
    )
    sys.exit(0)
except:
    sys.exit(1)
" 2>/dev/null; do
    echo "  Postgres no disponible, reintentando en 2s..."
    sleep 2
done
echo "Postgres listo. Iniciando app..."
python3 -c "import app; app.init_db()" 2>/dev/null || true
exec "$@"
