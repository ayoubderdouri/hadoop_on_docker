FROM eclipse-temurin:17-jre-jammy

ARG HADOOP_VERSION=3.5.0
ENV JAVA_HOME=/opt/java/openjdk
ENV HADOOP_HOME=/opt/hadoop
ENV HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop
ENV PATH="${JAVA_HOME}/bin:${HADOOP_HOME}/bin:${HADOOP_HOME}/sbin:${PATH}"

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    ca-certificates curl openssh-server procps netcat-openbsd gosu bash \
    python3 python3-pip python-is-python3 \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fL "https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz" \
    -o /tmp/hadoop.tar.gz \
    && tar -xzf /tmp/hadoop.tar.gz -C /opt \
    && mv "/opt/hadoop-${HADOOP_VERSION}" "${HADOOP_HOME}" \
    && rm /tmp/hadoop.tar.gz

RUN groupadd --gid 1000 hadoop \
    && useradd --uid 1000 --gid hadoop --create-home --shell /bin/bash hadoop \
    && mkdir -p /data/hdfs/namenode /data/hdfs/datanode /run/sshd \
    && chown -R hadoop:hadoop /data /opt/hadoop /home/hadoop

COPY config/ /opt/hadoop/etc/hadoop/
COPY scripts/start-container.sh /usr/local/bin/start-container.sh
COPY scripts/sshd_config /etc/ssh/sshd_config
RUN chmod +x /usr/local/bin/start-container.sh \
    && ssh-keygen -A \
    && mkdir -p /home/hadoop/.ssh \
    && chown -R hadoop:hadoop /home/hadoop/.ssh \
    && chmod 700 /home/hadoop/.ssh \
    && printf '\n[ -f /etc/profile.d/hadoop.sh ] && . /etc/profile.d/hadoop.sh\n' >> /home/hadoop/.bashrc \
    && printf 'export JAVA_HOME=/opt/java/openjdk\nexport HADOOP_HOME=/opt/hadoop\nexport HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop\nexport PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH\n' > /etc/profile.d/hadoop.sh \
    && chmod 644 /etc/profile.d/hadoop.sh \
    && chown hadoop:hadoop /home/hadoop/.bashrc

EXPOSE 22 9000 9870 8088 8042 19888
ENTRYPOINT ["/usr/local/bin/start-container.sh"]
