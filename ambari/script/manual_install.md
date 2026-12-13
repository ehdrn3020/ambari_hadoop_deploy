# Ambari 3.0.0 수동 설치 (Rocky 9)

`ambari/docker/download.sh`(빌드 시)와 `ambari/docker/entrypoint.sh`(기동 시)가 자동으로 하는 일을 명령어로 직접 실행

| 노드 | 역할 | 접속 |
|---|---|---|
| node1 (`hnode1.hadoop.ambari`) | PostgreSQL + ambari-server + ambari-agent | `docker exec -it node1 bash` |
| node2 (`hnode2.hadoop.ambari`) | ambari-agent | `docker exec -it node2 bash` |

> 비밀번호 `1234` 는 로컬 테스트용 가상 값입니다.

## 0. 사전 패키지 (Docker 이미지에는 이미 포함)

```bash
docker exec -it node1 bash

dnf -y install wget python3 python3-distro python3-psycopg2 postgresql-server postgresql-jdbc \
  java-1.8.0-openjdk-devel java-17-openjdk-devel
```

## 1. 다운로드 + 설치 (`download.sh`) — node1, node2

```bash
mkdir -p /tmp/ambari && cd /tmp/ambari

wget -nv -r -np -nd -e robots=off -A '*.rpm' --tries=3 --timeout=60 \
  https://www.apache-ambari.com/dist/ambari/3.0.0/rocky9/
ls ambari-*.rpm        # 파일이 없으면 여기서 멈추고 다운로드 문제 해결

# RPM 파일 직접 설치 (의존성은 Rocky 기본 repo 에서)
dnf -y install ./ambari-server-*.rpm ./ambari-agent-*.rpm

cd / && rm -rf /tmp/ambari
```

### `/rnd/ambari` 링크 (Dockerfile 과 동일)

Ambari 는 RPM 이 정한 원래 경로에 설치되고, `/rnd/ambari` 아래에 바로가기 링크만 모읍니다.

```bash
mkdir -p /rnd/ambari/server /rnd/ambari/agent /rnd/ambari/bin /var/log/ambari-server /var/log/ambari-agent
ln -s /etc/ambari-server/conf /rnd/ambari/server/conf
ln -s /var/log/ambari-server  /rnd/ambari/server/log
ln -s /var/lib/ambari-server  /rnd/ambari/server/lib
ln -s /usr/lib/ambari-server  /rnd/ambari/server/usr
ln -s /etc/ambari-agent/conf  /rnd/ambari/agent/conf
ln -s /var/log/ambari-agent   /rnd/ambari/agent/log
ln -s /var/lib/ambari-agent   /rnd/ambari/agent/lib
ln -s /usr/lib/ambari-agent   /rnd/ambari/agent/usr
ln -s /usr/sbin/ambari-server /rnd/ambari/bin/ambari-server
ln -s /usr/sbin/ambari-agent  /rnd/ambari/bin/ambari-agent

# 깨진 링크 확인 (출력이 없으면 정상)
find -L /rnd/ambari -maxdepth 2 -type l
```

| `/rnd/ambari/...` | 원래 경로 | 내용 |
|---|---|---|
| `bin/ambari-server`, `bin/ambari-agent` | `/usr/sbin/ambari-*` | 실행 명령 (PATH 에 있어 어디서든 실행 가능) |
| `server/conf` | `/etc/ambari-server/conf` | `ambari.properties`, `password.dat` |
| `server/log` | `/var/log/ambari-server` | `ambari-server.log`, `ambari-server.out` |
| `server/lib` | `/var/lib/ambari-server` | `resources/` (스택 정의, DDL SQL) |
| `server/usr` | `/usr/lib/ambari-server` | jar, 웹 UI |
| `agent/conf` | `/etc/ambari-agent/conf` | `ambari-agent.ini` |
| `agent/log` | `/var/log/ambari-agent` | `ambari-agent.log` |
| `agent/lib` | `/var/lib/ambari-agent` | `data/` (작업 결과), `cache/` |
| `agent/usr` | `/usr/lib/ambari-agent` | agent 프로그램 |

> `/usr/sbin/ambari-*`, `/usr/lib/ambari-*` 는 Ambari 2.x 기준 경로입니다. 3.0 에서 다르면 `rpm -ql ambari-server ambari-agent` 로 확인 후 링크를 맞춥니다.

## 2. PostgreSQL (`entrypoint.sh` start_postgres) — node1

```bash
mkdir -p /rnd/postgresql && chown postgres:postgres /rnd/postgresql
ln -s /rnd/postgresql /run/postgresql

# 최초 1회: DB 클러스터 생성
runuser -u postgres -- initdb -D /rnd/postgresql/data --auth-local=peer --auth-host=md5

# 기동
runuser -u postgres -- pg_ctl -D /rnd/postgresql/data -l /rnd/postgresql/postgresql.log -w start
runuser -u postgres -- psql -c 'select 1'      # 정상 접속 확인
```

최초 1회: ambari 계정·DB·스키마

```bash
runuser -u postgres -- psql -c "CREATE ROLE ambari LOGIN PASSWORD '1234'"
runuser -u postgres -- psql -c "CREATE DATABASE ambari OWNER ambari"
runuser -u postgres -- psql -d ambari -c "CREATE SCHEMA ambari AUTHORIZATION ambari"
runuser -u postgres -- psql -d ambari -c "ALTER ROLE ambari SET search_path TO ambari, public"

# Ambari 테이블 생성 (비밀번호 입력)
psql -h localhost -U ambari -d ambari -f /rnd/ambari/server/lib/resources/Ambari-DDL-Postgres-CREATE.sql
```

## 3. ambari-server 설정 (`entrypoint.sh` setup_server) — node1, 최초 1회

```bash
# 클러스터 서비스(Hive 등)가 쓸 JDBC 드라이버 등록
ambari-server setup --jdbc-db=postgres --jdbc-driver=/usr/share/java/postgresql-jdbc.jar

# -j: 클러스터용 Java 8 / --ambari-java-home: Ambari server 실행용 Java 17
ambari-server setup -s \
  -j /usr/lib/jvm/java-1.8.0-openjdk \
  --ambari-java-home /usr/lib/jvm/java-17-openjdk \
  --database=postgres --databasehost=localhost --databaseport=5432 \
  --databasename=ambari --postgresschema=ambari \
  --databaseusername=ambari --databasepassword='1234'
```

## 4. 기동 (`entrypoint.sh` start_agent)

node1

```bash
ambari-server start
sed -i "s/^hostname=.*/hostname=hnode1.hadoop.ambari/" /rnd/ambari/agent/conf/ambari-agent.ini
ambari-agent start
```

node2

```bash
sed -i "s/^hostname=.*/hostname=hnode1.hadoop.ambari/" /rnd/ambari/agent/conf/ambari-agent.ini
ambari-agent start
```

## 5. 확인

```bash
ambari-server status                                         # node1
ambari-agent status                                          # node1, node2
runuser -u postgres -- psql -d ambari -c '\dt ambari.*' | head   # 테이블 생성 확인
```

브라우저: http://localhost:8080 → 클러스터 마법사의 호스트 등록에서 **Perform manual registration on hosts** 선택

## 재시작 후

1~3 은 다시 하지 않고 기동만 합니다.

```bash
# node1
runuser -u postgres -- pg_ctl -D /rnd/postgresql/data -l /rnd/postgresql/postgresql.log -w start
ambari-server start
ambari-agent start
# node2
ambari-agent start
```

## 로그

| 대상 | 경로 |
|---|---|
| ambari-server | `/rnd/ambari/server/log/` (= `/var/log/ambari-server`) |
| ambari-agent | `/rnd/ambari/agent/log/` (= `/var/log/ambari-agent`) |
| 설치·기동 작업 결과 | `/rnd/ambari/agent/lib/data/` (= `/var/lib/ambari-agent/data`) |
| PostgreSQL | `/rnd/postgresql/postgresql.log` |
