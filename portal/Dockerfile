# Build context: repository root  (docker build -f portal/Dockerfile .)
FROM python:3.13-alpine
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
RUN pip install --no-cache-dir "markdown==3.11" \
 && adduser -D -u 10001 arcade
WORKDIR /app
COPY portal/app/ /app/
COPY portal/web/ /app/web/
COPY docs/ /app/docs/
COPY VERSION /app/VERSION
COPY CHANGELOG.md /app/CHANGELOG.md
ARG GIT_SHA=dev
ENV GIT_SHA=${GIT_SHA}
USER 10001:10001
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD python3 -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:8080/healthz',timeout=2).status==200 else 1)"
CMD ["python3", "-I", "/app/server.py"]
