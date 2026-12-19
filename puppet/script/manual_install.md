# OpenVox (Puppet) 8 수동 설치 (Rocky 9)

`puppet/docker` 이미지(OpenVox·Java 설치, `/rnd/puppet` 링크 포함)로 컨테이너를 띄운 뒤 server·agent 초기 설정과 기동을 직접 실행

| 노드 | 역할 | 접속 |
|---|---|---|
| pnode1 (`pnode1.hadoop.puppet`) | puppetserver + agent | `docker exec -it pnode1 bash` |
| pnode2 (`pnode2.hadoop.puppet`) | agent | `docker exec -it pnode2 bash` |

> OpenVox 는 Puppet 의 커뮤니티 포크입니다. 명령어(`puppet`, `puppetserver`)와 경로(`/etc/puppetlabs`)는 Puppet 과 같습니다.

## 경로 (`/rnd/puppet` 링크, Docker 이미지에서 생성)

| `/rnd/puppet/...` | 원래 경로 | 내용 |
|---|---|---|
| `bin` | `/opt/puppetlabs/bin` | `puppet`, `puppetserver` 등 실행 명령 |
| `conf` | `/etc/puppetlabs/puppet` | `puppet.conf`, `ssl/` (agent 인증서) |
| `server` | `/etc/puppetlabs/puppetserver` | server 설정, `ca/` (CA 인증서) |
| `code` | `/etc/puppetlabs/code` | `environments/production/manifests/site.pp`, 모듈 |
| `log` | `/var/log/puppetlabs` | server·agent 로그 |

## 1. puppetserver 초기 설정 — pnode1, 최초 1회

명령은 모두 `/rnd/puppet/bin` (= `/opt/puppetlabs/bin`) 에서 실행합니다. `PATH` 에도 등록돼 있어 `puppet` 만 입력해도 같습니다.

```bash
/rnd/puppet/bin/puppet config set server pnode1.hadoop.puppet --section main   # agent 가 접속할 server
#   → puppet.conf [main] 에 server = pnode1.hadoop.puppet 추가 (agent 가 이 주소:8140 으로 접속)
/rnd/puppet/bin/puppet config set autosign true --section server                # 로컬 테스트용: agent 인증서 자동 승인
#   → puppet.conf [server] 에 autosign = true 추가 (새 agent 의 인증서 요청을 관리자 승인 없이 바로 서명)
/rnd/puppet/bin/puppetserver ca setup                                           # CA·server 인증서 생성
#   → /rnd/puppet/server/ca/ 에 CA 인증서·키, /rnd/puppet/conf/ssl/ 에 server 인증서·키 생성
```

## 2. puppetserver 기동 — pnode1

systemd 가 없으므로 `foreground` 를 백그라운드로 실행합니다.

```bash
nohup /rnd/puppet/bin/puppetserver foreground > /rnd/puppet/log/puppetserver/foreground.log 2>&1 &

# running 이 나오면 기동 완료 (보통 20초~1분)
until curl -sk https://localhost:8140/status/v1/simple; do sleep 5; done; echo
```

## 3. agent 등록 — pnode1, pnode2

```bash
/rnd/puppet/bin/puppet config set server pnode1.hadoop.puppet --section main   # pnode1 은 1번에서 이미 설정
/rnd/puppet/bin/puppet agent -t
```

`puppet agent -t` 종료 코드: `0` 변경 없음, `2` 변경 적용됨(정상), `4`/`6` 실패 포함

## 재시작 후

설정·인증서는 컨테이너에 남아 있으므로(`docker compose stop`/`start`) 1·3 은 다시 하지 않고 기동만 합니다.
`docker compose down` 하면 컨테이너와 함께 사라지므로 1번부터 다시 합니다.

```bash
# pnode1
nohup /rnd/puppet/bin/puppetserver foreground > /rnd/puppet/log/puppetserver/foreground.log 2>&1 &
```

## 중지

```bash
pkill -f puppet-server-release.jar     # puppetserver
```

## 로그

| 대상 | 경로 |
|---|---|
| puppetserver 콘솔 출력 | `/rnd/puppet/log/puppetserver/foreground.log` |
| puppetserver | `/rnd/puppet/log/puppetserver/puppetserver.log` |
| agent 실행 결과 | `puppet agent -t` 화면 출력, `/opt/puppetlabs/puppet/cache/state/last_run_summary.yaml` |
