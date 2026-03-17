FROM public.ecr.aws/docker/library/node:20-alpine AS builder
WORKDIR /app

ENV NX_DAEMON=false
ENV NX_NO_NATIVE_HASHER=true

COPY package.json package-lock.json* ./
COPY apps/gateway/package.json ./apps/gateway/
COPY apps/*/package.json ./apps/*/
COPY libs/ ./libs/

RUN npm install --legacy-peer-deps --prefer-offline --no-audit --ignore-scripts && \
    npm cache clean --force

COPY nx.json tsconfig*.json ./
COPY apps/gateway ./apps/gateway
COPY libs ./libs

RUN npx nx build gateway && \
    npx nx copy-workspace-modules gateway

FROM public.ecr.aws/docker/library/node:20-alpine AS runner

WORKDIR /app

ENV NODE_ENV=production

COPY --from=builder /app/dist ./dist
COPY apps/gateway/package.json ./package.json
COPY package-lock.json* ./
COPY apps/gateway/entrypoint.sh ./entrypoint.sh

RUN npm install --omit=dev --legacy-peer-deps --prefer-offline --no-audit && \
    npm cache clean --force

RUN rm -rf /app/node_modules/@microservices && \
    mkdir -p /app/node_modules/@microservices

COPY --from=builder /app/dist/libs/core /app/node_modules/@microservices/core

RUN chmod +x entrypoint.sh


ENTRYPOINT [ "./entrypoint.sh" ]

CMD ["node","dist/apps/gateway/src/main.js"]
