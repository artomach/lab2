FROM apache/spark:3.5.3@sha256:d0f5d63bfbbffdbec08debb4911554ba671a2fa7398374db8db314d80328f576

ADD --checksum=sha256:cdf7357865d8d91764e0f147a2d76bc3e1e2b8792ddc0d3be329b3d34aaf218c --chmod=644 https://repo.maven.apache.org/maven2/org/apache/iceberg/iceberg-spark-runtime-3.5_2.12/1.7.1/iceberg-spark-runtime-3.5_2.12-1.7.1.jar /opt/spark/jars/
ADD --checksum=sha256:5d7c0baf877ee4296c4f98425165484404af4227fb487f1847a3cb1a577dfc3b --chmod=644 https://repo.maven.apache.org/maven2/org/apache/iceberg/iceberg-aws-bundle/1.7.1/iceberg-aws-bundle-1.7.1.jar /opt/spark/jars/

ADD --checksum=sha256:195a2bb70a614d75cf81530ead790b20d9c1e7d4ae5b424048d0e0c41c14dc9c --chmod=644 https://repo.maven.apache.org/maven2/org/apache/spark/spark-sql-kafka-0-10_2.12/3.5.3/spark-sql-kafka-0-10_2.12-3.5.3.jar /opt/spark/jars/
ADD --checksum=sha256:bcdeb0839671c9032d07be21d19b02faaa556369a7b3ab1a568ce34071b6ce53 --chmod=644 https://repo.maven.apache.org/maven2/org/apache/spark/spark-token-provider-kafka-0-10_2.12/3.5.3/spark-token-provider-kafka-0-10_2.12-3.5.3.jar /opt/spark/jars/
ADD --checksum=sha256:9d0a9058c8ede79db6e54ae378ed16fe8d1bead2894635a4aa6aa0b7981668c6 --chmod=644 https://repo.maven.apache.org/maven2/org/apache/kafka/kafka-clients/3.4.1/kafka-clients-3.4.1.jar /opt/spark/jars/
ADD --checksum=sha256:ea0505ee7515e58b1ac0e686e4d1a5d9f7d808e251a61bc371aa0595b9963f83 --chmod=644 https://repo.maven.apache.org/maven2/org/apache/commons/commons-pool2/2.11.1/commons-pool2-2.11.1.jar /opt/spark/jars/

USER root
RUN install -d -o 185 -g 185 /checkpoints
COPY spark-defaults.conf /opt/spark/conf/spark-defaults.conf
COPY accounts_scd.py /opt/lab/accounts_scd.py
USER 185
