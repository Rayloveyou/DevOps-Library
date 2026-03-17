# File: Dockerfile.app

## Re-comment the line below if run in local
# FROM ai-notex-base:latest  
FROM us-central1-docker.pkg.dev/notex-445302/staging-notex/notex-base:latest

COPY . .

ENV APP_MODULE=app.main:app \
    HOST=0.0.0.0 \
    PORT=3333 \
    WORKERS=1 \
    YDL_CONFIG_HOME=/home/appuser/.cache

EXPOSE 3333

CMD uvicorn ${APP_MODULE} --host ${HOST} --port ${PORT} --workers ${WORKERS} --limit-max-requests 10000
