# Ambari 3.0.0 기동 확인 가이드

`docker compose up -d` 후 Ambari 가 설치·기동됐는지 확인하고 웹 UI 에서 두 노드가 등록됐는지 봅니다.

## 1. 기동

```powershell
cd C:\Users\dgkang\DevProject\ambari_hadoop_deploy\ambari\docker
docker compose up -d --build      # Dockerfile 을 고쳤을 때만 --build
docker compose ps                 # node1, node2 가 running 이어야 함
```

## 2. 기동 로그

```powershell
docker compose logs node1 | findstr entrypoint
docker compose logs node2 | findstr entrypoint
```

정상이면 아래 순서로 찍히고 `실패` 문구가 없어야 합니다.

| node1 | node2 |
|---|---|
| `role=server host=hnode1.hadoop.ambari` | `role=agent host=hnode2.hadoop.ambari` |
| `PostgreSQL initdb` (최초 1회) | `ambari-agent start (server=hnode1.hadoop.ambari)` |
| `PostgreSQL start` | |
| `ambari DB/계정 생성 + 스키마 import` (최초 1회) | |
| `ambari-server setup (최초 1회)` | |
| `ambari-server start` | |
| `ambari-agent start (server=hnode1.hadoop.ambari)` | |

## 3. 컨테이너 안에서 확인

node1 (`docker exec -it node1 bash`)

```bash
ambari-server status                     # running 이어야 함
ambari-agent status
runuser -u postgres -- pg_ctl -D /rnd/postgresql/data status
ls -l /rnd/ambari /rnd/ambari/*          # 링크 확인
find -L /rnd/ambari -maxdepth 2 -type l  # 깨진 링크 (출력 없으면 정상)
```

node2 (`docker exec -it node2 bash`)

```bash
ambari-agent status
grep ^hostname /rnd/ambari/agent/conf/ambari-agent.ini   # hostname=hnode1.hadoop.ambari
```

## 4. 웹 UI

1. 브라우저에서 http://localhost:8080 접속 (server 기동 후 1~2분 걸릴 수 있음)
2. 기본 계정 `admin` / `admin` 으로 로그인 (로컬 테스트용, 공식 기본값)
3. 두 agent 가 등록됐는지 API 로 확인

```powershell
curl.exe -s -u admin:admin http://localhost:8080/api/v1/hosts
```

`hnode1.hadoop.ambari`, `hnode2.hadoop.ambari` 두 개가 보이면 정상입니다.

4. 클러스터 설치를 이어서 하려면 **Launch Install Wizard**
   - Select Version: `BIGTOP 3.3.0`
   - Install Options: Target Hosts 에 `hnode1.hadoop.ambari`, `hnode2.hadoop.ambari` 입력 → **Perform manual registration on hosts** 선택
   - Confirm Hosts: 두 호스트가 `Success` 이면 등록 완료

## 5. 정리

```powershell
docker compose stop        # 멈춤 (/rnd 데이터 유지, start 시 entrypoint 가 다시 기동)
docker compose down        # 삭제 (/rnd 포함 컨테이너 내용 모두 사라짐)
```
