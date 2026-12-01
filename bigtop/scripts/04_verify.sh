#!/usr/bin/env bash
# 04_verify.sh - 단일 노드 Bigtop 3.6.0 동작 확인 (일반 계정으로 실행, HDFS 홈 생성에 sudo 사용)
#   bash bigtop/scripts/04_verify.sh
set -u
U=$(whoami); T=/user/$U/bigtop_poc
SERVICES="zookeeper-server hadoop-hdfs-namenode hadoop-hdfs-datanode hadoop-yarn-resourcemanager
hadoop-yarn-nodemanager hadoop-mapreduce-historyserver hive-metastore hive-server2 hbase-master hbase-regionserver"

check() { echo; echo "== $1"; shift; "$@" && echo "[OK]" || echo "[FAIL]"; }

echo "== 서비스 상태"
for s in $SERVICES; do printf "  %-32s %s\n" $s "$(systemctl is-active $s)"; done

sudo -u hdfs hdfs dfs -mkdir -p /user/$U && sudo -u hdfs hdfs dfs -chown $U /user/$U

check "ZooKeeper"         zookeeper-client -server localhost:2181 ls /
check "HDFS put/cat"      bash -c "hdfs dfs -mkdir -p $T && echo bigtop-poc | hdfs dfs -put -f - $T/test.txt && hdfs dfs -cat $T/test.txt"
check "YARN MapReduce pi" yarn jar /usr/lib/hadoop-mapreduce/hadoop-mapreduce-examples.jar pi 2 10
check "Hive beeline"      beeline -u jdbc:hive2://localhost:10000/ -n $U -e "create database if not exists bigtop_poc; show databases;"
check "Spark SparkPi"     spark-submit --master yarn --class org.apache.spark.examples.SparkPi /usr/lib/spark/examples/jars/spark-examples.jar 10
check "Spark SQL (Hive 메타스토어에 bigtop_poc 가 보여야 함)" spark-sql --master yarn -e "show databases;"
check "HBase"             bash -c "printf \"create 'bigtop_poc','f'\nput 'bigtop_poc','r1','f:c','v1'\nscan 'bigtop_poc'\ndisable 'bigtop_poc'\ndrop 'bigtop_poc'\n\" | hbase shell -n"

beeline -u jdbc:hive2://localhost:10000/ -n $U -e "drop database if exists bigtop_poc;" >/dev/null 2>&1
hdfs dfs -rm -r -f -skipTrash $T >/dev/null 2>&1
