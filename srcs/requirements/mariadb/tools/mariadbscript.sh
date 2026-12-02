#!/bin/bash

set -eu

DB_PASSWORD_USER=$(cat /run/secrets/path_userdb)
DB_PASSWORD_ROOT=$(cat /run/secrets/path_rootdb)

mkdir -p /var/lib/mysql # creates datadir
mkdir -p /run/mysqld # creates runtime files
# (gives ownership to these directories)
chown -R mysql:mysql /var/lib/mysql /run/mysqld # makes it so user mysql can read and write on these two directories

if [ ! -d "/var/lib/mysql/mysql" ]; then #checks wether mysql aka MariaDB hasn't been initialized
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql
fi

if [ -f /var/lib/mysql/.configured ]; then # checks wether the database info has already been built so executes MariaDB immediately
    exec mariadbd --user=mysql --datadir=/var/lib/mysql
fi

# Starts the MariaDB server as a background process
mariadbd --user=mysql --datadir=/var/lib/mysql --socket=/run/mysqld/mysqld.sock --skip-networking &
PID=$!

echo "PID = $PID"

for i in {1..10}; do
	# pings the mariadb daemon through the socket
    if mariadb-admin --socket=/run/mysqld/mysqld.sock ping --silent; then
        break
    fi

    if [ "$i" -eq 10 ]; then
        echo "MariaDB failed to start"
        exit 1
    fi
	echo "Pinging MariaDB"
    sleep 1
done

echo "MariaDB is workin"

# Enters the db as root and creates wp, users, grants permissions
mariadb --socket=/run/mysqld/mysqld.sock -u root << EOF
CREATE DATABASE IF NOT EXISTS \`wordpress\`;
CREATE USER IF NOT EXISTS '${INTRA_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD_USER}';
ALTER USER '${INTRA_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD_USER}';
GRANT ALL PRIVILEGES ON \`wordpress\`.* TO '${INTRA_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_PASSWORD_ROOT}';
FLUSH PRIVILEGES;
EOF

# shutsdown the daemon since the service has to be PID 1
mariadb-admin --socket=/run/mysqld/mysqld.sock -u root --password="${DB_PASSWORD_ROOT}" shutdown

# Waits for the shutdown
wait "$PID"

# this file is created to know if the database is initialized or not
touch /var/lib/mysql/.configured

# replaces the first pid as mariadb daemon
exec mariadbd --user=mysql --datadir=/var/lib/mysql