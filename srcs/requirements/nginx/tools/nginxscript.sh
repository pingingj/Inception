#!/bin/bash

set -eu

# creates directory for certificate and key
mkdir -p /etc/nginx/ssl/

# creates self signed certificate version x509 with the key in the directory
openssl req -x509 -nodes -days 365 \
	-newkey rsa:2048 \
	-keyout /etc/nginx/ssl/inception.key \
	-out /etc/nginx/ssl/inception.crt \
	-subj "/C=PT/ST=Lisbon/L=Lisbon/O=42/OU=Inception/CN=dgarcez-.42.fr"

# executes nginx as pid 1
exec nginx -g "daemon off;"