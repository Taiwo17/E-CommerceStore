# Stage 1: Build React application

FROM node:22-alpine AS builder

WORKDIR /app

COPY package*.json ./

RUN npm ci

COPY . .

# ARG REACT_APP_USER_SERVICE_URL=/api/users
# ARG REACT_APP_PRODUCT_SERVICE_URL=/api/products
# ARG REACT_APP_CART_SERVICE_URL=/api/cart
# ARG REACT_APP_ORDER_SERVICE_URL=/api/orders

ARG REACT_APP_USER_SERVICE_URL=/
ARG REACT_APP_PRODUCT_SERVICE_URL=/
ARG REACT_APP_CART_SERVICE_URL=/
ARG REACT_APP_ORDER_SERVICE_URL=/

ENV REACT_APP_USER_SERVICE_URL=$REACT_APP_USER_SERVICE_URL
ENV REACT_APP_PRODUCT_SERVICE_URL=$REACT_APP_PRODUCT_SERVICE_URL
ENV REACT_APP_CART_SERVICE_URL=$REACT_APP_CART_SERVICE_URL
ENV REACT_APP_ORDER_SERVICE_URL=$REACT_APP_ORDER_SERVICE_URL

RUN npm run build

# ============================================
# Stage 2: Production Nginx image
# ============================================
FROM nginx:1.27-alpine AS production

# Remove default Nginx static files
RUN rm -rf /usr/share/nginx/html/*

# Copy React production build
COPY --from=builder --chown=nginx:nginx /app/build /usr/share/nginx/html

# Copy custom Nginx configuration
COPY --chown=nginx:nginx nginx.conf /etc/nginx/conf.d/default.conf

# Configure Nginx for non-root execution
RUN sed -i \
    -e 's/listen       80;/listen       8080;/' \
    -e 's/listen  80;/listen  8080;/' \
    /etc/nginx/conf.d/default.conf \
    && mkdir -p \
    /var/cache/nginx/client_temp \
    /var/cache/nginx/proxy_temp \
    /var/cache/nginx/fastcgi_temp \
    /var/cache/nginx/uwsgi_temp \
    /var/cache/nginx/scgi_temp \
    /var/run \
    && chown -R nginx:nginx \
    /var/cache/nginx \
    /var/run \
    /var/log/nginx \
    /usr/share/nginx/html \
    && touch /var/run/nginx.pid \
    && chown nginx:nginx /var/run/nginx.pid

# Run Nginx as a non-root user
USER nginx

EXPOSE 8080

CMD ["nginx", "-g", "daemon off;"]