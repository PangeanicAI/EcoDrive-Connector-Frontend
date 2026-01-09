# ===========================================
# EcoDrive Connector Interface - Dockerfile
# ===========================================

# Stage 1: Build Angular application
FROM node:18.16-alpine AS builder

WORKDIR /app
COPY . ./
RUN npm install && npm run build

# Stage 2: Serve with nginx
FROM nginx:alpine

ENV NGINX_HOME=/usr/share/nginx
ENV DOCUMENT_ROOT=${NGINX_HOME}/html/ecodrive-connector-interface

# Create directory structure
RUN mkdir -p ${DOCUMENT_ROOT} && chmod 755 ${DOCUMENT_ROOT}

# Copy built application
COPY --from=builder /app/dist/ecodrive-connector-interface ${DOCUMENT_ROOT}

# Copy entrypoint script
COPY ./docker/assets/scripts/docker-entrypoint.sh ${NGINX_HOME}/

# Environment config
ENV ENVIRONMENT_CFG=${DOCUMENT_ROOT}/assets/config/app.config.json \
    ENVIRONMENT_CFG_TPL=${DOCUMENT_ROOT}/assets/config/app.config.template.json \
    ENVIRONMENT_CFG_TMP=/tmp/app.config.temp.json

# Copy config template
COPY ./src/assets/config/app.config.template.json ${ENVIRONMENT_CFG_TPL}
COPY ./src/assets/config/app.config.template.json ${ENVIRONMENT_CFG}

# Set permissions
RUN chmod ug+w ${ENVIRONMENT_CFG} && chmod ug+x ${NGINX_HOME}/docker-entrypoint.sh

# Copy nginx config
COPY ./docker/default.conf /etc/nginx/conf.d/default.conf

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=10s --retries=3 --start-period=40s \
  CMD curl -f http://localhost:8080/ecodrive-connector-interface/ || exit 1

ENTRYPOINT ["sh", "-c", "${NGINX_HOME}/docker-entrypoint.sh"]
