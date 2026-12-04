FROM nginx:1.27-alpine

ARG DEPLOY_DIR=dist/deployments/dev
COPY ${DEPLOY_DIR}/ /usr/share/nginx/html/

EXPOSE 80
