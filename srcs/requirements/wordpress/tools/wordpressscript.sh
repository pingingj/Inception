#!/bin/bash

set -eu

# creates shell vars for secrets
WP_PASSWORD_USER=$(cat /run/secrets/path_wpuser)
WP_PASSWORD_ADMIN=$(cat /run/secrets/path_wpadmin)
DB_PASSWORD_USER=$(cat /run/secrets/path_userdb)

# enters directory with wordpress files
cd /var/www/html

echo "Waiting for MariaDB..."

# until mariadb-admin ping \
#     --host=mariadb \
#     --user="$INTRA_USER" \
#     --password="$DB_PASSWORD_USER" \
#     --silent; do
#     sleep 2
# done

# checking if mariaDB is available
for i in {1..10}; do
	echo "Pinging MariaDB"
    if mariadb-admin ping --host=mariadb --user="$INTRA_USER" --password="$DB_PASSWORD_USER" \
    	--silent; then
        break
    fi

    if [ "$i" -eq 10 ]; then
        echo "MariaDB is unavailable"
        exit 1
    fi
    sleep 1
done

echo "MariaDB is ready."

# downloads wordpress if core files are missing
if [ ! -f wp-load.php ]; then
    wp core download --allow-root --debug
fi

# checking if wp config has been made
if [ ! -f wp-config.php ]; then
    wp config create --dbname="$DATABASE_NAME" --dbuser="$INTRA_USER" --dbpass="$DB_PASSWORD_USER" \
        --dbhost="mariadb:3306" --allow-root
fi

# creates wp page if wordpress is installed
if ! wp core is-installed --allow-root; then
    wp core install --url="$WP_URL" --title="$WP_TITLE" --admin_user="$WP_ADMIN_NAME" --admin_password="$WP_PASSWORD_ADMIN" \
        --admin_email="$WP_ADMIN_MAIL" --skip-email --allow-root
    
    wp user create "$WP_USERNAME" "$WP_USER_MAIL" --user_pass="$WP_PASSWORD_USER" --role="author" \
        --allow-root
fi

# executes php-fpm as pid 1
exec php-fpm8.2 -F