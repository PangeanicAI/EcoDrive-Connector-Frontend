#!/bin/bash

# ===========================================
# EcoDrive Connector Interface - Build & Push to ECR
# ===========================================

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuración por defecto
AWS_REGION="${AWS_REGION:-eu-west-1}"
ECR_REPOSITORY="${ECR_REPOSITORY:-ecodrive-connector-interface}"
IMAGE_TAG="${IMAGE_TAG:-latest}"

# Función para mostrar uso
usage() {
    echo "Uso: $0 [opciones]"
    echo ""
    echo "Opciones:"
    echo "  -r, --region      Región de AWS (default: eu-west-1)"
    echo "  -n, --name        Nombre del repositorio ECR (default: ecodrive-connector-interface)"
    echo "  -t, --tag         Tag de la imagen (default: latest)"
    echo "  -a, --account     AWS Account ID (requerido)"
    echo "  -h, --help        Mostrar esta ayuda"
    echo ""
    echo "Ejemplo:"
    echo "  $0 -a 123456789012 -r eu-west-1 -t v1.0.0"
    exit 1
}

# Parsear argumentos
while [[ $# -gt 0 ]]; do
    case $1 in
        -r|--region)
            AWS_REGION="$2"
            shift 2
            ;;
        -n|--name)
            ECR_REPOSITORY="$2"
            shift 2
            ;;
        -t|--tag)
            IMAGE_TAG="$2"
            shift 2
            ;;
        -a|--account)
            AWS_ACCOUNT_ID="$2"
            shift 2
            ;;
        -h|--help)
            usage
            ;;
        *)
            echo -e "${RED}Error: Argumento desconocido $1${NC}"
            usage
            ;;
    esac
done

# Validar AWS Account ID
if [ -z "$AWS_ACCOUNT_ID" ]; then
    echo -e "${RED}Error: AWS Account ID es requerido (-a)${NC}"
    usage
fi

# Variables derivadas
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
FULL_IMAGE_NAME="${ECR_REGISTRY}/${ECR_REPOSITORY}:${IMAGE_TAG}"

echo -e "${GREEN}=========================================="
echo "EcoDrive Connector Interface - ECR Build"
echo "==========================================${NC}"
echo ""
echo -e "AWS Account:    ${YELLOW}${AWS_ACCOUNT_ID}${NC}"
echo -e "AWS Region:     ${YELLOW}${AWS_REGION}${NC}"
echo -e "Repository:     ${YELLOW}${ECR_REPOSITORY}${NC}"
echo -e "Image Tag:      ${YELLOW}${IMAGE_TAG}${NC}"
echo -e "Full Image:     ${YELLOW}${FULL_IMAGE_NAME}${NC}"
echo ""

# Paso 1: Login en ECR
echo -e "${GREEN}[1/4] Autenticando en ECR...${NC}"
aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REGISTRY}

# Paso 2: Crear repositorio si no existe
echo -e "${GREEN}[2/4] Verificando repositorio ECR...${NC}"
aws ecr describe-repositories --repository-names ${ECR_REPOSITORY} --region ${AWS_REGION} 2>/dev/null || \
    aws ecr create-repository --repository-name ${ECR_REPOSITORY} --region ${AWS_REGION} --image-scanning-configuration scanOnPush=true

# Paso 3: Build de la imagen
echo -e "${GREEN}[3/4] Construyendo imagen Docker...${NC}"
docker build -f docker/Dockerfile -t ${ECR_REPOSITORY}:${IMAGE_TAG} .

# Tag para ECR
docker tag ${ECR_REPOSITORY}:${IMAGE_TAG} ${FULL_IMAGE_NAME}

# Paso 4: Push a ECR
echo -e "${GREEN}[4/4] Subiendo imagen a ECR...${NC}"
docker push ${FULL_IMAGE_NAME}

echo ""
echo -e "${GREEN}=========================================="
echo "✅ Imagen subida correctamente!"
echo "==========================================${NC}"
echo ""
echo -e "Imagen disponible en:"
echo -e "${YELLOW}${FULL_IMAGE_NAME}${NC}"
echo ""
echo -e "Para usar en docker-compose:"
echo -e "${YELLOW}image: ${FULL_IMAGE_NAME}${NC}"

