FROM apache/kafka:4.1.1@sha256:0bc1bb2478f45b6cea78864df86acdc11e8df2c5172477819a4d12942cbe5d40

USER root
ADD --checksum=sha256:3664f6b2cb8e3f09ffad2f4e4d97749a3d4d5820efc83141c1e27956d1a0fcdd https://repo.maven.apache.org/maven2/io/debezium/debezium-connector-postgres/3.3.2.Final/debezium-connector-postgres-3.3.2.Final-plugin.tar.gz /tmp/debezium-postgres.tar.gz
RUN mkdir -p /opt/kafka/plugins && tar -xzf /tmp/debezium-postgres.tar.gz -C /opt/kafka/plugins
COPY worker.properties /opt/kafka/config/lab-connect.properties

USER appuser
CMD ["/opt/kafka/bin/connect-distributed.sh", "/opt/kafka/config/lab-connect.properties"]
