# Build context: repository root  (docker build -f hostprep/Dockerfile .)
FROM alpine:3.22
RUN apk add --no-cache bash kmod iproute2 curl unzip
COPY hostprep/hostprep.sh /usr/local/bin/hostprep.sh
COPY host/macvlan-shim.sh /usr/local/bin/macvlan-shim.sh
COPY scripts/ /seed/scripts/
COPY launchers/ /seed/launchers/
COPY portal/config/catalog.json /seed/config/catalog.json
COPY config/gameservers/quake3/server.cfg /seed/config/gameservers/quake3/server.cfg
COPY config/gameservers/openarena/server.cfg /seed/config/gameservers/openarena/server.cfg
COPY VERSION /seed/VERSION
RUN chmod 755 /usr/local/bin/hostprep.sh /usr/local/bin/macvlan-shim.sh
ENTRYPOINT ["/usr/local/bin/hostprep.sh"]
