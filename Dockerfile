FROM debian:trixie-slim AS fetch
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl tar  && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp/dist
RUN curl -fSL https://github.com/fxtc/fxtc/releases/download/v0.18.1.1-fxtc/FxTC-Linux.tar.gz -o archive.tar.gz && echo "65e86df678000e806eea1f963b6e1482bb85772e0e6d194717a3b52def9df1b7  archive.tar.gz" | sha256sum -c - && mkdir -p /out /tmp/bin && tar -xf archive.tar.gz -C /out && install -m 0755 $(find /out -type f -name fxtcd | head -n1) /tmp/bin/fxtcd && install -m 0755 $(find /out -type f -name fxtc-cli | head -n1) /tmp/bin/fxtc-cli

FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl libstdc++6 && rm -rf /var/lib/apt/lists/*
RUN groupadd --gid 10001 fxtc && useradd --uid 10001 --gid 10001 --create-home --home-dir /home/fxtc --shell /usr/sbin/nologin fxtc && mkdir -p /home/fxtc/.fxtc && chown -R 10001:10001 /home/fxtc
COPY --from=fetch /tmp/bin/fxtcd /usr/local/bin/fxtcd
COPY --from=fetch /tmp/bin/fxtc-cli /usr/local/bin/fxtc-cli
COPY licenses/upstream-COPYING /usr/share/doc/fxtc/upstream-COPYING
ENV HOME=/home/fxtc
WORKDIR /home/fxtc
COPY --chmod=755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
USER 10001:10001
VOLUME ["/home/fxtc/.fxtc"]
EXPOSE 9468
HEALTHCHECK --interval=5m --timeout=10s --start-period=2m --retries=3 CMD fxtc-cli -datadir=/home/fxtc/.fxtc getblockcount >/dev/null || exit 1
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["-datadir=/home/fxtc/.fxtc", "-conf=/home/fxtc/.fxtc/fxtc.conf", "-printtoconsole"]
