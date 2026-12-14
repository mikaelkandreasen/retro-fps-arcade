# ioquake3 dedicated server. Game data (pak0.pk3 etc.) is NEVER baked in: it is mounted at /data.
FROM debian:trixie-slim
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
 && apt-get install -y --no-install-recommends ioquake3-server ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && useradd -r -u 10001 -m -d /home/q3 q3
COPY entrypoint.sh /entrypoint.sh
RUN chmod 0755 /entrypoint.sh
USER 10001:10001
EXPOSE 27960/udp
ENTRYPOINT ["/entrypoint.sh"]
