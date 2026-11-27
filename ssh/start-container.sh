#!/bin/sh
set -eu
if [ "${ENABLE_SSH:-false}" = "true" ]; then
  mkdir -p /home/hadoop/.ssh
  if [ -f /run/ssh/authorized_keys ]; then cp /run/ssh/authorized_keys /home/hadoop/.ssh/authorized_keys; else : > /home/hadoop/.ssh/authorized_keys; fi
  chown -R hadoop:hadoop /home/hadoop/.ssh
  chmod 700 /home/hadoop/.ssh
  chmod 600 /home/hadoop/.ssh/authorized_keys
  /usr/sbin/sshd
fi
if [ "$#" -eq 0 ]; then set -- hdfs namenode; fi
exec gosu hadoop "$@"
