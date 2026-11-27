# Hadoop 3.5.0 Docker cluster (Windows / Docker Desktop)

A five-container learning cluster:
- `namenode`: HDFS NameNode + SSH access
- `datanode1`, `datanode2`: HDFS DataNodes
- `resourcemanager`: YARN ResourceManager
- `nodemanager`: YARN NodeManager

Java 17, Hadoop 3.5.0, HDFS replication factor 2.

> This is a multi-container Docker cluster, not the exact single-VM pseudo-distributed layout from the original TP. The original TP may use a SecondaryNameNode and replication factor 1.

## Requirements
- Docker Desktop with Docker Compose v2
- At least 6 GB RAM available to Docker Desktop is recommended

## Start
Open PowerShell in this folder:

```powershell
Copy-Item .env.example .env
# Optional: edit .env and change HADOOP_PASSWORD
docker compose build
docker compose up -d
docker compose ps
```

The local-lab default password is `HadoopLab@2026` if you do not create/edit `.env`.
Change it before use. Do not expose port 2222 to an untrusted network.

## SSH to the NameNode
```powershell
ssh -p 2222 hadoop@localhost
```
Use the password from `.env` (or the default above).

Optional public-key authentication:
1. Generate a key on Windows: `ssh-keygen -t ed25519 -C "hadoop-lab"`
2. Append the PUBLIC key to `ssh/authorized_keys`:
   ```powershell
   Get-Content "$env:USERPROFILE\.ssh\id_ed25519.pub" | Add-Content .\ssh\authorized_keys
   ```
3. Recreate the NameNode container so the entrypoint copies the key:
   ```powershell
   docker compose up -d --force-recreate namenode
   ```
4. Connect:
   ```powershell
   ssh -i "$env:USERPROFILE\.ssh\id_ed25519" -p 2222 hadoop@localhost
   ```

Never share `id_ed25519` (private key). Only `id_ed25519.pub` is public.

## Environment inside SSH
The image and SSH startup configure:
- `JAVA_HOME=/opt/java/openjdk`
- `HADOOP_HOME=/opt/hadoop`
- `HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop`
- `PATH` includes Java, Hadoop `bin`, and Hadoop `sbin`
- Python 3 (`python3` and `python`) and `pip3`

Test:
```bash
java -version
hdfs version
hdfs dfs -ls /
python --version
python3 --version
pip3 --version
```

## HDFS quick test
Inside SSH:
```bash
hdfs dfs -mkdir -p /tp/data /tp/input /tp/output
hdfs dfs -ls /tp
```

From PowerShell, copy a local file into the NameNode container and upload it to HDFS:
```powershell
"Hello Hadoop!" | Out-File -Encoding ascii test.txt
docker compose cp .\test.txt namenode:/tmp/test.txt
docker compose exec namenode hdfs dfs -put -f /tmp/test.txt /tp/input/
docker compose exec namenode hdfs dfs -cat /tp/input/test.txt
```

## Web interfaces
- HDFS NameNode: http://localhost:9870
- YARN ResourceManager: http://localhost:8088
- NodeManager: http://localhost:8042

## Useful commands
```powershell
docker compose ps
docker compose logs -f namenode
docker compose logs -f datanode1
docker compose logs -f resourcemanager
docker compose down
```

To rebuild the image while retaining HDFS named volumes:
```powershell
docker compose down
docker compose build --no-cache
docker compose up -d
```

Rebuild after adding Python before connecting over SSH; the container must use the updated image.

**Do not use `docker compose down -v`** unless you intentionally want to delete the HDFS data volumes.

## Important notes
- Password authentication is enabled for this local lab. Use a strong password and do not publish port 2222 to the Internet.
- `HADOOP_PASSWORD` is supplied to the NameNode container only.
- HDFS data is persisted in Docker named volumes.
- If this is a brand-new empty NameNode volume, Hadoop initializes its storage on first startup. Do not manually format an existing NameNode volume.
