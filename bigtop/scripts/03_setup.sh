#!/usr/bin/env bash
# 03_setup.sh - 단일 노드 설정 + 초기화 + 서비스 기동 (root)
#   sudo bash bigtop/scripts/03_setup.sh   (다시 실행해도 초기화는 한 번만 함)
set -euo pipefail

# XML 설정에 property 추가 (이미 있으면 건너뜀)
add_prop() { grep -q "<name>$2</name>" $1 || sed -i "s#</configuration>#  <property><name>$2</name><value>$3</value></property>\n</configuration>#" $1; }

add_prop /etc/hadoop/conf/core-site.xml hadoop.proxyuser.hive.hosts  '*'
add_prop /etc/hadoop/conf/core-site.xml hadoop.proxyuser.hive.groups '*'
add_prop /etc/hive/conf/hive-site.xml   hive.metastore.uris thrift://localhost:9083
cp /etc/hive/conf/hive-site.xml /etc/spark/conf/

cat > /etc/hbase/conf/hbase-site.xml <<'EOF'
<?xml version="1.0"?>
<configuration>
  <property><name>hbase.cluster.distributed</name><value>true</value></property>
  <property><name>hbase.rootdir</name><value>hdfs://localhost:8020/hbase</value></property>
  <property><name>hbase.zookeeper.quorum</name><value>localhost</value></property>
</configuration>
EOF

# ZooKeeper
[ -f /var/lib/zookeeper/myid ] || sudo -u zookeeper zookeeper-server-initialize --myid=1
systemctl start zookeeper-server

# HDFS
[ -d /var/lib/hadoop-hdfs/cache/hdfs/dfs/name/current ] || sudo -u hdfs hdfs namenode -format -nonInteractive
systemctl start hadoop-hdfs-namenode hadoop-hdfs-datanode
/usr/lib/hadoop/libexec/init-hdfs.sh            # /tmp, /user/*, /hbase 등 HDFS 기본 디렉터리

# YARN / MapReduce
systemctl start hadoop-yarn-resourcemanager hadoop-yarn-nodemanager hadoop-mapreduce-historyserver

# Hive (Derby 메타스토어 스키마는 처음 한 번만)
cd /var/lib/hive
sudo -u hive /usr/lib/hive/bin/schematool -dbType derby -info >/dev/null 2>&1 \
  || sudo -u hive /usr/lib/hive/bin/schematool -dbType derby -initSchema
systemctl start hive-metastore hive-server2

# HBase
systemctl start hbase-master hbase-regionserver
