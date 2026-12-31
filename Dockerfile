# The official image, with our settings. To upgrade Grafana, change the version and its sha256 together.
FROM docker.io/grafana/grafana:13.4.1@sha256:5733544633c2af3000acf7cb689848aaa9a87f8562d15e3f27b3f0f1341263a7
USER 0
# Less to patch: the newest system packages, and no readers for databases we do not have.
RUN apk upgrade --no-cache \
 && cd /usr/share/grafana/data/plugins-bundled \
 && ls | grep -v -x -e canvas -e loki -e prometheus | xargs rm -r
COPY config/ /config/
USER 10001
EXPOSE 8080
# The disk is the only place it may write.
ENV GF_PATHS_DATA=/data GF_PATHS_PLUGINS=/data/plugins TMPDIR=/data
ENTRYPOINT ["/run.sh", "--config=/config/grafana.ini"]
