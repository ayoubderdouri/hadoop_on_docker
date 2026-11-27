#!/usr/bin/env bash
set -euo pipefail

export JAVA_HOME="${JAVA_HOME:-/opt/java/openjdk}"
export HADOOP_HOME="${HADOOP_HOME:-/opt/hadoop}"
export HADOOP_CONF_DIR="${HADOOP_CONF_DIR:-/opt/hadoop/etc/hadoop}"
export PATH="${JAVA_HOME}/bin:${HADOOP_HOME}/bin:${HADOOP_HOME}/sbin:${PATH}"

# Keep the Hadoop environment available to non-login and SSH shells.
cat > /etc/profile.d/hadoop.sh <<'EOF'
export JAVA_HOME=/opt/java/openjdk
export HADOOP_HOME=/opt/hadoop
export HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop
export PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH
EOF

if [[ "${ENABLE_SSH:-false}" == "true" ]]; then
  if [[ -n "${HADOOP_PASSWORD:-}" ]]; then
    echo "hadoop:${HADOOP_PASSWORD}" | chpasswd
  fi

  install -d -o hadoop -g hadoop -m 700 /home/hadoop/.ssh
  if [[ -f /run/ssh/authorized_keys ]]; then
    install -o hadoop -g hadoop -m 600 /run/ssh/authorized_keys /home/hadoop/.ssh/authorized_keys
  fi

  /usr/sbin/sshd
fi

if [[ $# -eq 0 ]]; then
  echo "No service command supplied."
  exit 1
fi

exec gosu hadoop "$@"
