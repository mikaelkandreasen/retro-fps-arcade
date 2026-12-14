# Samba-deling til spilfiler (kun LAN). Bygges fra repoet; ingen tredjeparts-image.
FROM alpine:3.22
RUN apk add --no-cache samba samba-common-tools
COPY samba/entrypoint.sh /entrypoint.sh
RUN chmod 0755 /entrypoint.sh
EXPOSE 445/tcp
ENTRYPOINT ["/entrypoint.sh"]
