FROM nginx:1.27-alpine

COPY nginx.conf /etc/nginx/nginx.conf

# Prepare writable temporary directories for non-root Nginx
RUN mkdir -p \
    /tmp/client_temp \
    /tmp/proxy_temp \
    /tmp/fastcgi_temp \
    /tmp/uwsgi_temp \
    /tmp/scgi_temp \
    && chown -R nginx:nginx \
    /tmp/client_temp \
    /tmp/proxy_temp \
    /tmp/fastcgi_temp \
    /tmp/uwsgi_temp \
    /tmp/scgi_temp

# Run Nginx as a non-root user
USER nginx

EXPOSE 8080
