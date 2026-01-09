# EDC Data Dashboard

**Please note: This repository does not contain production-grade code and is only intended for demonstration purposes.**

EDC Data Dashboard is a dev frontend application for [EDC Management API](https://github.com/eclipse-edc/Connector).

## Documentation

Developer documentation can be found under [docs/developer](docs/developer/), where the main concepts and decisions are captured as [decision records](docs/developer/decision-records/).

## Running the frontend locally

Should you want to run the frontend on your development machine, you'll have to configure some backend values. Those are stored in `app.config.json`, and
by default contain the following:

```json
{
  "managementApiUrl": "{{managementApiUrl}}",
  "catalogUrl": "{{catalogUrl}}",
  "storageAccount": "{{account}}",
  "storageExplorerLinkTemplate": "storageexplorer://v=1&accountid=/subscriptions/{{subscriptionId}}/resourceGroups/{{resourceGroup}}/providers/Microsoft.Storage/storageAccounts/{{account}}&subscriptionid={{subscriptionId}}&resourcetype=Azure.BlobContainer&resourcename={{container}}"
}
```

Substitute the values as necessary:

- `apiKey`: enter here what your EDC instance expects in th `x-api-key` header
- `catalogUrl`: prepend your connector URL, e.g. `http://localhost`, assuming your catalog endpoint is exposed at port 8181, which is the default
- `managementApiUrl`: prepend your connector URL, e.g. `http://localhost`, assuming your IDS endpoint is exposed at port 9191
- `storageAccount`: insert the name of an Azure Blob Storage account to which the connector has access, otherwise data transfers won't work.

**Be extra careful NOT to commit those changes, as they might leak potentially sensitive information!!!**

As some extra safety consider running `git udpate-index --assume-unchanged src/assets/config/app.config.json` before changing this file.

## Running a frondend and two connectors locally (for demo purpose)

To test the correct functionality locally you can spin up a local docker compose
that will load two `data-dashboard`s service and two `connector`s, one for consumer
and one for provider.

Just start the docker compose.

```shell
docker compose up
```

Consumer data-dashboard will be available at `http://localhost:18080`
Provider data-dashboard will be available at `http://localhost:28080`

### Running DataDashboard from the host machine (for debugging purpose)

To have a quicker development cycle, you can also run the DataDashboard from the
host machine using `npm start`, sending request against the connector loaded by
docker compose.
First you need to change the `app.config.json` this way:

```json
{
  ...
  "managementApiUrl": "http://localhost:4200/management",
  "catalogUrl": "http://localhost:4200/management",
  ...
}
```

Then start the local DataDashboard:

```shell
npm start
```

The DataDashboard will be available at `http://localhost:4200`

## Deploy with Docker and Environment Variables

The easiest way to deploy EcoDrive Connector Interface is using Docker with environment variables.

### 1. Create your `.env` file

Copy the example file and configure your values:

```bash
cp env.example .env
```

Edit `.env` with your configuration:

```env
# API URLs del conector EDC
MANAGEMENT_API_URL=http://your-connector:19193/management
CATALOG_URL=http://your-connector:19193/management/federatedcatalog
SHARED_URL=http://your-connector:19196/shared

# Identificador del participante
PARTICIPANT_ID=your-connector-id

# OAuth2 / Keycloak Configuration
OAUTH2_ISSUER=http://your-keycloak:8080/realms/dataspace
OAUTH2_REDIRECT_PATH=/ecodrive-connector-interface
OAUTH2_CLIENT_ID=dataspace-users
OAUTH2_SCOPE=openid profile email
OAUTH2_RESPONSE_TYPE=code
OAUTH2_SHOW_DEBUG_INFO=false
OAUTH2_ALLOWED_URLS=http://your-frontend-url
```

### 2. Build and run with Docker Compose

```bash
docker compose -f docker-compose.ecodrive.yml up -d
```

The application will be available at `http://localhost:8080/ecodrive-connector-interface`

### 3. Or run with Docker directly

```bash
# Build the image
docker build -f docker/Dockerfile -t ecodrive-interface .

# Run with environment variables
docker run -d \
  --name ecodrive-interface \
  -p 8080:8080 \
  --env-file .env \
  ecodrive-interface
```

### Environment Variables Reference

| Variable                 | Description                    | Required |
| ------------------------ | ------------------------------ | -------- |
| `MANAGEMENT_API_URL`     | EDC Management API URL         | ✅       |
| `CATALOG_URL`            | Federated Catalog URL          | ✅       |
| `SHARED_URL`             | Shared services URL            | ✅       |
| `PARTICIPANT_ID`         | Connector participant ID       | ✅       |
| `STORAGE_ACCOUNT`        | Storage account name           | ❌       |
| `STORAGE_LINK_TEMPLATE`  | Storage explorer link template | ❌       |
| `OAUTH2_ISSUER`          | Keycloak/OAuth2 issuer URL     | ✅       |
| `OAUTH2_REDIRECT_PATH`   | OAuth2 redirect path           | ✅       |
| `OAUTH2_CLIENT_ID`       | OAuth2 client ID               | ✅       |
| `OAUTH2_SCOPE`           | OAuth2 scopes                  | ✅       |
| `OAUTH2_RESPONSE_TYPE`   | OAuth2 response type           | ✅       |
| `OAUTH2_SHOW_DEBUG_INFO` | Show OAuth2 debug info         | ❌       |
| `OAUTH2_ALLOWED_URLS`    | Allowed URLs for OAuth2 token  | ✅       |

---

## Deploy to AWS ECR

### Prerequisites

- AWS CLI configured with appropriate credentials
- Docker installed
- Permissions to push to ECR

### Build and Push to ECR

Use the provided script:

```bash
# Make script executable (first time only)
chmod +x scripts/build-and-push-ecr.sh

# Build and push
./scripts/build-and-push-ecr.sh \
  -a YOUR_AWS_ACCOUNT_ID \
  -r eu-west-1 \
  -t v1.0.0
```

Or manually:

```bash
# Variables
AWS_ACCOUNT_ID=123456789012
AWS_REGION=eu-west-1
ECR_REPO=ecodrive-connector-interface
IMAGE_TAG=latest

# Login to ECR
aws ecr get-login-password --region $AWS_REGION | \
  docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Create repository (if not exists)
aws ecr create-repository --repository-name $ECR_REPO --region $AWS_REGION

# Build
docker build -f docker/Dockerfile -t $ECR_REPO:$IMAGE_TAG .

# Tag and Push
docker tag $ECR_REPO:$IMAGE_TAG $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO:$IMAGE_TAG
docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO:$IMAGE_TAG
```

### Use in Docker Compose

```yaml
services:
  ecodrive-interface:
    image: ${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/ecodrive-connector-interface:latest
    ports:
      - "8080:8080"
    environment:
      - MANAGEMENT_API_URL=http://your-connector:19193/management
      - CATALOG_URL=http://your-connector:19193/management/federatedcatalog
      - SHARED_URL=http://your-connector:19196/shared
      - PARTICIPANT_ID=your-connector-id
      - OAUTH2_ISSUER=http://keycloak:8080/realms/dataspace
      - OAUTH2_REDIRECT_PATH=/ecodrive-connector-interface
      - OAUTH2_CLIENT_ID=dataspace-users
      - OAUTH2_SCOPE=openid profile email
      - OAUTH2_RESPONSE_TYPE=code
      - OAUTH2_SHOW_DEBUG_INFO=false
      - OAUTH2_ALLOWED_URLS=http://your-frontend:8080,http://your-connector:19193
```

> ⚠️ **Important**: Remember to change `OAUTH2_REDIRECT_PATH` from `/inesdata-connector-interface` to `/ecodrive-connector-interface` if migrating from INESData.

---

## Deploy to Azure

Create a resource group and container registry:

```bash
export RESOURCE_GROUP=edc-data-dashboard
export ACR_NAME=edcdatadashboard
az group create --resource-group $RESOURCE_GROUP --location westeurope -o none
az acr create --resource-group $RESOURCE_GROUP --name $ACR_NAME --sku Standard --location westeurope --admin-enabled -o none
```

Dockerize the application and push it to the registry by running:

```bash
az acr build --registry $ACR_NAME --image edc-showcase/edc-data-dashboard:latest .
```

The docker image is now ready to be deployed to Azure Container Instances (ACI). The `app.config.json` file contains configuration which is fetched by the application at startup. This file can be overridden at deployment time by mounting a secret on `assets/config`. For each deployment you need to provide the corresponding connector backend URL, the storage account name and the API key using this secret. Deploy to ACI using the following command:

```bash
export CONNECTOR_DATA_URL=<CONNECTOR_DATA_URL>
export CONNECTOR_CATALOG_URL=<CONNECTOR_CATALOG_URL>
export STORAGE_ACCOUNT=<STORAGE_ACCOUNT>
export API_KEY=<API_KEY>

# deploy to ACI (when prompted for credentials use the username/password as available in Azure Portal: ACR->Access Keys)
az container create --image ${ACR_NAME}.azurecr.io/edc-showcase/edc-data-dashboard:latest \
--resource-group $RESOURCE_GROUP \
--name edc-data-dashboard \
--secrets "app.config.json"="{\"managementApiUrl\": \"$CONNECTOR_DATA_URL\", \"catalogUrl\": \"$CONNECTOR_CATALOG_URL\", \"storageAccount\": \"$STORAGE_ACCOUNT\", \"apiKey\": \"$API_KEY\"}" \
--secrets-mount-path /usr/share/nginx/html/assets/config \
--dns-name-label edc-data-dashboard
```

## Contributing

See [how to contribute](https://github.com/eclipse-dataspaceconnector/DataSpaceConnector/blob/main/CONTRIBUTING.md) for details.

# Acknowledgements

EcoDrive is a Data Space connector interface for managing and sharing data in a secure and efficient way. This project is based on the Eclipse Dataspace Connector (EDC) and provides a user-friendly interface for data management operations.

## Credits

This project is derived from the INESData Connector Interface, originally developed as part of the INESData project (https://inesdata-project.eu/), a Spanish Incubator of Data Spaces and AI Services.
