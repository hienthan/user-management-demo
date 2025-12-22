#!/bin/sh
# Init PostgreSQL database nếu chưa có
# Alpine Linux không có su với suid, nên dùng cách khác

if [ ! -f /var/lib/postgresql/data/PG_VERSION ]; then
    echo "Initializing PostgreSQL database..."
    # Init database as postgres user (supervisor sẽ chạy script này với user=postgres)
    /usr/bin/initdb -D /var/lib/postgresql/data
    
    echo "Starting PostgreSQL temporarily for setup..."
    /usr/bin/pg_ctl -D /var/lib/postgresql/data -l /var/log/postgresql.log start
    sleep 3
    
    echo "Creating database testdb..."
    /usr/bin/createdb testdb || true
    
    if [ -f /docker-entrypoint-initdb.d/01_init.sql ]; then
        echo "Running init.sql..."
        /usr/bin/psql -d testdb -f /docker-entrypoint-initdb.d/01_init.sql || true
    fi
    
    if [ -f /docker-entrypoint-initdb.d/02_seed.sql ]; then
        echo "Running seed.sql..."
        /usr/bin/psql -d testdb -f /docker-entrypoint-initdb.d/02_seed.sql || true
    fi
    
    echo "Stopping PostgreSQL (supervisor will start it)..."
    /usr/bin/pg_ctl -D /var/lib/postgresql/data stop || true
fi

# Start PostgreSQL normally
exec /usr/bin/postgres -D /var/lib/postgresql/data

