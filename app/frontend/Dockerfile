FROM nginx:stable-alpine AS prod
RUN apk upgrade --no-cache
ENV API_UPSTREAM=api:5000
COPY default.conf.template /etc/nginx/templates/default.conf.template
COPY index.html app.js config.js style.css /usr/share/nginx/html/
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget -qO- http://127.0.0.1/ || exit 1