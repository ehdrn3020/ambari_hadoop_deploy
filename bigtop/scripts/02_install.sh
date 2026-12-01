#!/usr/bin/env bash
# 02_install.sh - Bigtop 3.6.0 repo 등록 + 단일 노드 패키지 설치 (root)
#   sudo bash bigtop/scripts/02_install.sh
set -euo pipefail
PACKAGES="
java-1.8.0-openjdk-devel
zookeeper-server
hadoop-conf-pseudo
hive hive-metastore hive-server2
spark-core
hbase-master hbase-regionserver
"

# Apache 공식 repo 정의 (gpgcheck=1 → dnf 가 GPG 서명 검증)
curl -fsS -o /etc/yum.repos.d/bigtop.repo \
  https://archive.apache.org/dist/bigtop/bigtop-3.6.0/repos/rockylinux-9/bigtop.repo

dnf install -y $PACKAGES
rpm -qa | grep -E '^(bigtop|zookeeper|hadoop|hive|spark|hbase)' | sort
