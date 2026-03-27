# Guia para construir imagen Docker y subirla a ECR

Este proyecto debe construirse con `docker/Dockerfile` para que funcione la inyeccion de variables de entorno en runtime (`envsubst` sobre `app.config.template.json`).

## 1) Requisitos

- Docker instalado y funcionando.
- AWS CLI v2 instalado.
- Permisos en AWS para:
  - `ecr:GetAuthorizationToken`
  - `ecr:BatchCheckLayerAvailability`
  - `ecr:InitiateLayerUpload`
  - `ecr:UploadLayerPart`
  - `ecr:CompleteLayerUpload`
  - `ecr:PutImage`
- Repositorio ECR creado (ejemplo: `ecodrive/connector-frontend`).

## 2) Variables de trabajo

Define tus variables antes de construir y subir:

```bash
export AWS_REGION=eu-west-1
export AWS_ACCOUNT_ID=123456789012
export ECR_REPO=ecodrive/connector-frontend
export IMAGE_TAG=1.0.4
export IMAGE_URI=${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPO}:${IMAGE_TAG}
```

## 3) Build local de la imagen (Dockerfile correcto)

Importante: usa `-f docker/Dockerfile`.

```bash
docker build -f docker/Dockerfile -t ${ECR_REPO}:${IMAGE_TAG} .
```

Prueba local rapida:

```bash
docker run --rm -p 8001:8080 \
  -e MANAGEMENT_API_URL=http://ecodrive.pangeanic.com:19193/management \
  -e CATALOG_URL=http://ecodrive.pangeanic.com:19193/management/federatedcatalog \
  -e SHARED_URL=http://ecodrive.pangeanic.com:19196/shared \
  -e PARTICIPANT_ID=connector-c1 \
  -e STORAGE_ACCOUNT=company2assets \
  -e STORAGE_LINK_TEMPLATE=storageexplorer://v=1 \
  -e OAUTH2_ISSUER=http://ecodrive.pangeanic.com:8080/realms/dataspace \
  -e OAUTH2_REDIRECT_PATH=/ecodrive-connector-interface \
  -e OAUTH2_CLIENT_ID=dataspace-users \
  -e OAUTH2_SCOPE="openid profile email" \
  -e OAUTH2_RESPONSE_TYPE=code \
  -e OAUTH2_SHOW_DEBUG_INFO=true \
  -e OAUTH2_ALLOWED_URLS=http://ecodrive.pangeanic.com:19193,http://ecodrive.pangeanic.com:19196 \
  ${ECR_REPO}:${IMAGE_TAG}
```

## 4) Login en ECR

```bash
aws ecr get-login-password --region ${AWS_REGION} \
  | docker login --username AWS --password-stdin \
    ${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com
```

## 5) Tag y push a ECR

```bash
docker tag ${ECR_REPO}:${IMAGE_TAG} ${IMAGE_URI}
docker push ${IMAGE_URI}
```

## 6) Uso desde docker-compose

Ejemplo de servicio consumiendo la imagen publicada:

```yaml
connector-interface-c1:
  image: 123456789012.dkr.ecr.eu-west-1.amazonaws.com/ecodrive/connector-frontend:1.0.4
  ports:
    - "8001:8080"
  environment:
    - MANAGEMENT_API_URL=http://ecodrive.pangeanic.com:19193/management
    - CATALOG_URL=http://ecodrive.pangeanic.com:19193/management/federatedcatalog
    - SHARED_URL=http://ecodrive.pangeanic.com:19196/shared
    - PARTICIPANT_ID=connector-c1
    - STORAGE_ACCOUNT=company2assets
    - STORAGE_LINK_TEMPLATE=storageexplorer://v=1
    - OAUTH2_ISSUER=http://ecodrive.pangeanic.com:8080/realms/dataspace
    - OAUTH2_REDIRECT_PATH=/ecodrive-connector-interface
    - OAUTH2_CLIENT_ID=dataspace-users
    - OAUTH2_SCOPE=openid profile email
    - OAUTH2_RESPONSE_TYPE=code
    - OAUTH2_SHOW_DEBUG_INFO=true
    - OAUTH2_ALLOWED_URLS=http://ecodrive.pangeanic.com:19193,http://ecodrive.pangeanic.com:19196
```

## 7) Validacion despues del despliegue

Verifica que el archivo de runtime se genero con tus valores:

```bash
docker exec -it <container_id> \
  cat /usr/share/nginx/html/ecodrive-connector-interface/assets/config/app.config.json
```

Si aparecen literales como `$MANAGEMENT_API_URL`, entonces faltan variables de entorno en el contenedor.

## 8) Errores comunes

- Construir con `Dockerfile` de raiz en lugar de `docker/Dockerfile`.
- No exponer `8080` en el contenedor (`ports: "8001:8080"`).
- `OAUTH2_ALLOWED_URLS` sin los endpoints reales que llaman los servicios del frontend.
- No hacer login a ECR en la region correcta.
