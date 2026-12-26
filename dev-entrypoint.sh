#!/bin/bash
set -e

echo "Installing gems..."
bundle install

echo "Waiting for MySQL..."
# MariaDB client 11.4+ verifies the server certificate by default, which fails with MySQL's self-signed one
until mysqladmin ping --skip-ssl-verify-server-cert -h"$BUCKY_DB_HOSTNAME" -u"$BUCKY_DB_USERNAME" -p"$BUCKY_DB_PASSWORD" --silent; do
  echo "MySQL is unavailable - sleeping"
  sleep 2
done

echo "MySQL is up - executing command"
exec "$@"
