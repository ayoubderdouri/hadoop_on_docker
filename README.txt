Hadoop 3.5.0 - Docker Compose (5 containers)
================================================

Cluster topology
- namenode: HDFS metadata service
- datanode1 + datanode2: HDFS block storage
- resourcemanager: YARN resource scheduler
- nodemanager: YARN worker/execution service

Prerequisites
- Docker Desktop for Windows, using the WSL 2 backend.
- In Docker Desktop > Settings > Resources, allocate at least 6 GB RAM
  (8 GB recommended) if your computer has enough memory.
- Open PowerShell in this extracted folder.
- The container image includes Python 3 (`python3`, `python`) and `pip3`.

1) Build the Hadoop 3.5.0 image
  docker compose build

2) Format HDFS ONCE, before the first start
  docker compose run --rm --no-deps namenode hdfs namenode -format

3) Start the five containers
  docker compose up -d

4) Check container status
  docker compose ps

5) Check the web interfaces
- HDFS NameNode: http://localhost:9870
- YARN ResourceManager: http://localhost:8088
- NodeManager: http://localhost:8042

6) Check the two DataNodes and HDFS health
  docker compose exec namenode hdfs dfsadmin -report

7) Try HDFS commands
  docker compose exec namenode hdfs dfs -mkdir -p /tp
  docker compose exec namenode hdfs dfs -put /opt/hadoop/README.txt /tp/
  docker compose exec namenode hdfs dfs -ls /tp
  docker compose exec namenode hdfs dfs -cat /tp/README.txt

   From an SSH session to the NameNode, check Python:
   python --version
   python3 --version
   pip3 --version

8) Run a sample MapReduce calculation
  docker compose exec namenode hadoop jar /opt/hadoop/share/hadoop/mapreduce/hadoop-mapreduce-examples-3.5.0.jar pi 2 10

9) View logs if something does not start
  docker compose logs -f namenode
  docker compose logs -f datanode1
  docker compose logs -f datanode2
  docker compose logs -f resourcemanager
  docker compose logs -f nodemanager

10) Stop the cluster (data is preserved)
  docker compose down

DANGER - delete all HDFS data and start from scratch
  docker compose down -v
Only use this when you intentionally want to erase the HDFS volumes.
Then repeat the one-time format command and start the cluster.

Notes
- The Apache TP PDF uses a pseudo-distributed single-machine setup and replication=1.
  This Compose project is a multi-container learning cluster with two DataNodes,
  so dfs.replication is set to 2.
- The NameNode format command is only for first installation (or after deleting
  the volumes). Never format on every startup.
- depends_on controls start order, not full readiness. If a DataNode fails during
  initial startup, inspect its logs and run:
    docker compose restart datanode1 datanode2
- This is a lab setup, not a secured production cluster. It runs without Kerberos.
