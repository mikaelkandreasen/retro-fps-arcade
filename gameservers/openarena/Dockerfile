# OpenArena dedikeret server (ioquake3-baseret, GPL). Programfiler og data bages IKKE ind:
# openarena-0.8.8.zip pakkes ud i /srv/retro-arcade/engines/openarena og mountes skrivebeskyttet på /data.
FROM debian:trixie-slim
RUN useradd -r -u 10001 -m -d /home/oa oa
COPY entrypoint.sh /entrypoint.sh
RUN chmod 0755 /entrypoint.sh
USER 10001:10001
EXPOSE 27960/udp
ENTRYPOINT ["/entrypoint.sh"]
