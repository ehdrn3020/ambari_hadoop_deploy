#!/usr/bin/env bash
# entrypoint.sh - 컨테이너 시작 시 Ambari 기동 (systemd 없음: 모두 bin 으로 실행)
#   AMBARI_ROLE=server : PostgreSQL + ambari-server + ambari-agent   (node1)
#   AMBARI_ROLE=agent  : ambari-agent                                (node2)
#   초기화(initdb, DB 생성, ambari-server setup)는 처음 한 번만 하고, 재시작 때는 기동만 함
#   어느 단계가 실패해도 컨테이너는 유지해서 들어가 확인할 수 있게 함
set -uo pipefail

ROLE=${AMBARI_ROLE:-agent}
SERVER_HOST=${AMBARI_SERVER_HOST:-hnode1.hadoop.ambari}
DB_NAME=${AMBARI_DB_NAME:-ambari}
DB_USER=${AMBARI_DB_USER:-ambari}
DB_PASS=${AMBARI_DB_PASSWORD:-1234}

PGDATA=/rnd/postgresql/data
JAVA8=/usr/lib/jvm/java-1.8.0-openjdk         # 클러스터(Bigtop 스택)용
JAVA17=/usr/lib/jvm/java-17-openjdk           # Ambari server 실행용
DDL=/var/lib/ambari-server/resources/Ambari-DDL-Postgres-CREATE.sql
SETUP_DONE=/rnd/ambari/.setup_done

log() { echo "[entrypoint] $*"; }
pg()  { runuser -u postgres -- "$@"; }

start_postgres() {
  mkdir -p /rnd/postgresql && chown postgres:postgres /rnd/postgresql
  if [ ! -s $PGDATA/PG_VERSION ]; then
    log "PostgreSQL initdb"
    pg initdb -D $PGDATA --auth-local=peer --auth-host=md5 >/dev/null || return 1
  fi
  log "PostgreSQL start"
  pg pg_ctl -D $PGDATA -l /rnd/postgresql/postgresql.log -w start || return 1

  if ! pg psql -tAc "select 1 from pg_roles where rolname='$DB_USER'" | grep -q 1; then
    log "ambari DB/계정 생성 + 스키마 import"
    pg psql -v ON_ERROR_STOP=1 -q \
      -c "CREATE ROLE $DB_USER LOGIN PASSWORD '$DB_PASS'" \
      -c "CREATE DATABASE $DB_NAME OWNER $DB_USER" || return 1
    pg psql -v ON_ERROR_STOP=1 -q -d $DB_NAME \
      -c "CREATE SCHEMA $DB_USER AUTHORIZATION $DB_USER" \
      -c "ALTER ROLE $DB_USER SET search_path TO $DB_USER, public" || return 1
    PGPASSWORD=$DB_PASS psql -h localhost -U $DB_USER -d $DB_NAME -v ON_ERROR_STOP=1 -q -f $DDL || return 1
  fi
}

setup_server() {
  [ -f $SETUP_DONE ] && return 0
  log "ambari-server setup (최초 1회)"
  ambari-server setup --jdbc-db=postgres --jdbc-driver=/usr/share/java/postgresql-jdbc.jar || return 1
  ambari-server setup -s \
    -j $JAVA8 --ambari-java-home $JAVA17 \
    --database=postgres --databasehost=localhost --databaseport=5432 \
    --databasename=$DB_NAME --postgresschema=$DB_USER \
    --databaseusername=$DB_USER --databasepassword="$DB_PASS" || return 1
  touch $SETUP_DONE
}

start_agent() {
  log "ambari-agent start (server=$SERVER_HOST)"
  sed -i "s/^hostname=.*/hostname=$SERVER_HOST/" /etc/ambari-agent/conf/ambari-agent.ini
  ambari-agent start
}

log "role=$ROLE host=$(hostname -f)"
if [ "$ROLE" = server ]; then
  start_postgres && setup_server && { log "ambari-server start"; ambari-server start; } \
    || log "server 기동 실패: 로그 /rnd/ambari/server/log/, /rnd/postgresql/postgresql.log"
fi
start_agent || log "agent 기동 실패: 로그 /rnd/ambari/agent/log/"

# 컨테이너 유지용 포그라운드 프로세스
exec sleep infinity
