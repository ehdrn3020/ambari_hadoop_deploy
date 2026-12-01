# Bigtop 3.6.0 단일 노드 PoC

Rocky Linux 9 서버 1대에 **Bigtop 3.6.0 BOM 버전 스택**을 공식 repo로 설치하고, 함께 동작하는지 확인합니다.

| 버전 | Hadoop | Hive | Spark | HBase | ZooKeeper |
|---|---|---|---|---|---|
| Bigtop 3.6.0 BOM | 3.4.3 | 4.0.1 | 3.5.8 | 2.6.5 | 3.8.4 |

> Bigtop은 BOM에 정한 버전 조합으로 Hadoop 배포판을 **빌드하고(패키징), 배포하고, 테스트하는(스모크 테스트)** 도구입니다.
> 이 PoC는 Bigtop이 빌드한 패키지를 dnf로 설치하고, `scripts/`로 기본 동작을, `smoke_test/`로 Bigtop 스모크 테스트를 확인합니다.

## 구조

```
bigtop/
├── scripts/
│   ├── 01_check_env.sh   # 사전 점검 (읽기 전용)
│   ├── 02_install.sh     # Bigtop repo 등록 + dnf 설치
│   ├── 03_setup.sh       # 설정 + 초기화 + 서비스 기동
│   └── 04_verify.sh      # ZooKeeper / HDFS / YARN / Hive / Spark / HBase 동작 확인
└── smoke_test/           # Bigtop 스모크 테스트 수동 실행 가이드
```

## 실행

```bash
bash      bigtop/scripts/01_check_env.sh
sudo bash bigtop/scripts/02_install.sh
sudo bash bigtop/scripts/03_setup.sh
bash      bigtop/scripts/04_verify.sh
```

## 준비

- OS: Rocky Linux 9 
- sudo 권한
- 외부 통신: `repos.bigtop.apache.org:80`, `archive.apache.org:443`, `dist.apache.org:443`(GPG 키)
- Java 8 (`java-1.8.0-openjdk-devel`, 02에서 설치)


## 원복

```bash
sudo systemctl stop hbase-regionserver hbase-master hive-server2 hive-metastore \
  hadoop-mapreduce-historyserver hadoop-yarn-nodemanager hadoop-yarn-resourcemanager \
  hadoop-hdfs-datanode hadoop-hdfs-namenode zookeeper-server
sudo dnf remove 'bigtop-*' 'zookeeper*' 'hadoop*' 'hive*' 'spark*' 'hbase*'
sudo rm -f /etc/yum.repos.d/bigtop.repo
```

## 검증 결과

| 항목 | 결과 | 비고 |
|---|---|---|
| ZooKeeper |  |  |
| HDFS put/cat |  |  |
| YARN MapReduce pi |  |  |
| Hive beeline |  |  |
| Spark SparkPi |  |  |
| Spark SQL (Hive 메타스토어) |  |  |
| HBase shell |  |  |
