FROM node:14-alpine AS builder


RUN mkdir -p /opt/wc-admin-build/
RUN mkdir -p /opt/wc-admin-build/code/
RUN mkdir -p /opt/wc-admin-build/prod/

WORKDIR /opt/wc-admin-build/

COPY code/ /opt/wc-admin-build/

RUN ls

RUN yarn global add @angular/cli@12.0.5
RUN yarn global add typescript@4.2.4
RUN yarn global add x-frame-options --save
RUN yarn install

RUN yarn buildProd

RUN rm -rf node_modules

RUN ls /opt/wc-admin-build/prod/

FROM nginx:stable-alpine
LABEL version="2.0"

# Remove default files
RUN rm -rf  /etc/nginx/sites-available/default
RUN rm -rf /etc/nginx/nginx.conf

# Copy nginx configs
COPY vauld-enterpriseadmin-frontend/config/nginx.conf /etc/nginx/nginx.conf
COPY vauld-enterpriseadmin-frontend/config/nginx_default.conf /etc/nginx/sites-available/default

WORKDIR /usr/share/nginx/html
COPY --from=builder /opt/wc-admin-build/prod/ .
COPY vauld-enterpriseadmin-frontend/config/Staticfile /opt/wc-admin-build/prod/Staticfile

EXPOSE 80