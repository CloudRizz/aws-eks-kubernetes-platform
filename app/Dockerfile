# Use the pinned NGINX 1.30.9 unprivileged Alpine image
FROM nginx/nginx-unprivileged:stable-alpine@sha256:4d4a6da0f8f556d28219a23cf9560936a6c340575989adb5446e56847bf74829

# Temporarily elevate privileges to patch vulnerable packages
USER root

# Remediate known BusyBox vulnerabilities
RUN apk add --no-cache \
    busybox=1.37.0-r35 \
    busybox-binsh=1.37.0-r35 \
    ssl_client=1.37.0-r35

# Copy application files and licence
COPY index.html favicon.ico LICENSE.txt /usr/share/nginx/html/

# Copy application assets
COPY js/ /usr/share/nginx/html/js/
COPY meta/ /usr/share/nginx/html/meta/
COPY style/main.css /usr/share/nginx/html/style/main.css
COPY style/fonts/ /usr/share/nginx/html/style/fonts/

# Run as a non-root user
USER 101

# Document the application listening port
EXPOSE 8080