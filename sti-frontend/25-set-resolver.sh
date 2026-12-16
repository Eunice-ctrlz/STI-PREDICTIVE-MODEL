#!/bin/sh
set -e

RESOLVER=$(awk '/^nameserver/ {print $2; exit}' /etc/resolv.conf)
if [ -z "$RESOLVER" ]; then
    RESOLVER="8.8.8.8"
fi
sed -i "s/__NGINX_RESOLVER__/${RESOLVER}/g" /etc/nginx/conf.d/default.conf
