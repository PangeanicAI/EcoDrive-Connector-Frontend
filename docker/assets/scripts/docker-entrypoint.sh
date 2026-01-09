#!/bin/sh

# ===========================================
# EcoDrive Connector Interface - Docker Entrypoint
# ===========================================
#
# REQUIRED ENV VARS:
# - MANAGEMENT_API_URL
# - CATALOG_URL
# - SHARED_URL
# - PARTICIPANT_ID
# - OAUTH2_ISSUER
# - OAUTH2_REDIRECT_PATH
# - OAUTH2_CLIENT_ID
# - OAUTH2_SCOPE
# - OAUTH2_RESPONSE_TYPE
# - OAUTH2_SHOW_DEBUG_INFO
# - OAUTH2_ALLOWED_URLS
#
# OPTIONAL ENV VARS:
# - STORAGE_ACCOUNT
# - STORAGE_LINK_TEMPLATE
#

echo "=========================================="
echo "EcoDrive Connector Interface"
echo "=========================================="
echo ""

# Mostrar configuración (sin datos sensibles)
echo "Configuración detectada:"
echo "  - Management API: ${MANAGEMENT_API_URL:-NOT SET}"
echo "  - Catalog URL: ${CATALOG_URL:-NOT SET}"
echo "  - Shared URL: ${SHARED_URL:-NOT SET}"
echo "  - Participant ID: ${PARTICIPANT_ID:-NOT SET}"
echo "  - OAuth2 Issuer: ${OAUTH2_ISSUER:-NOT SET}"
echo "  - OAuth2 Client ID: ${OAUTH2_CLIENT_ID:-NOT SET}"
echo ""

# Remplaza los valores de configuracion en entorno con variables de entorno
if test -f "$ENVIRONMENT_CFG_TPL"; then
    echo "Generando configuración desde template..."
    envsubst < $ENVIRONMENT_CFG_TPL > $ENVIRONMENT_CFG_TMP && cp $ENVIRONMENT_CFG_TMP $ENVIRONMENT_CFG
    echo "Configuración generada correctamente"
    echo ""
else
    echo "ERROR: No existe fichero plantilla de configuracion en $ENVIRONMENT_CFG_TPL"
    exit 1
fi

echo "Iniciando servidor web nginx en puerto 8080..."
echo "=========================================="
# Execute nginx with same parameters defined in nginx:stable official dockerfile
nginx -g 'daemon off;'
