# OpenVox (Puppet) 8 수동 설치 (Rocky 9)

`puppet/docker/Dockerfile`(빌드 시)이 하는 설치와 server·agent 초기 설정을 명령어로 직접 실행

| 노드 | 역할 | 접속 |
|---|---|---|
| pnode1 (`pnode1.hadoop.puppet`) | puppetserver + agent | `docker exec -it pnode1 bash` |
| pnode2 (`pnode2.hadoop.puppet`) | agent | `docker exec -it pnode2 bash` |

> OpenVox 는 Puppet 의 커뮤니티 포크입니다. 명령어(`puppet`, `puppetserver`)와 경로(`/etc/puppetlabs`)는 Puppet 과 같습니다.

## 1. 설치 (Dockerfile 과 동일, Docker 이미지에는 이미 포함) — pnode1, pnode2

```bash
# OpenVox 저장소 등록 → 버전 고정 설치 (Java 17 등 의존성은 dnf 가 자동 설치)
dnf -y install https://yum.voxpupuli.org/openvox8-release-el-9.noarch.rpm
dnf -y install openvox-agent-8.34.0 openvox-server-8.19.0

export PATH=/opt/puppetlabs/bin:$PATH          # Docker 이미지는 ENV 로 이미 설정

# puppetserver 힙 2g → 로컬 테스트용 축소
sed -i 's/-Xms2g -Xmx2g/-Xms512m -Xmx1g/' /etc/sysconfig/puppetserver
```

### `/rnd/puppet` 링크 (Dockerfile 과 동일)

```bash
mkdir -p /rnd/puppet
ln -s /opt/puppetlabs/bin          /rnd/puppet/bin
ln -s /etc/puppetlabs/puppet       /rnd/puppet/conf
ln -s /etc/puppetlabs/puppetserver /rnd/puppet/server
ln -s /etc/puppetlabs/code         /rnd/puppet/code
ln -s /var/log/puppetlabs          /rnd/puppet/log
```

| `/rnd/puppet/...` | 원래 경로 | 내용 |
|---|---|---|
| `bin` | `/opt/puppetlabs/bin` | `puppet`, `puppetserver` 등 실행 명령 |
| `conf` | `/etc/puppetlabs/puppet` | `puppet.conf`, `ssl/` (agent 인증서) |
| `server` | `/etc/puppetlabs/puppetserver` | server 설정, `ca/` (CA 인증서) |
| `code` | `/etc/puppetlabs/code` | `environments/production/manifests/site.pp`, 모듈 |
| `log` | `/var/log/puppetlabs` | server·agent 로그 |

## 2. puppetserver 초기 설정 — pnode1, 최초 1회

명령은 모두 `/rnd/puppet/bin` (= `/opt/puppetlabs/bin`) 에서 실행합니다. `PATH` 에도 등록돼 있어 `puppet` 만 입력해도 같습니다.

```bash
/rnd/puppet/bin/puppet config set server pnode1.hadoop.puppet --section main   # agent 가 접속할 server
#   → puppet.conf [main] 에 server = pnode1.hadoop.puppet 추가 (agent 가 이 주소:8140 으로 접속)
/rnd/puppet/bin/puppet config set autosign true --section server                # 로컬 테스트용: agent 인증서 자동 승인
#   → puppet.conf [server] 에 autosign = true 추가 (새 agent 의 인증서 요청을 관리자 승인 없이 바로 서명)
/rnd/puppet/bin/puppetserver ca setup                                           # CA·server 인증서 생성
#   → /rnd/puppet/server/ca/ 에 CA 인증서·키, /rnd/puppet/conf/ssl/ 에 server 인증서·키 생성
```

## 3. puppetserver 기동 — pnode1

systemd 가 없으므로 `foreground` 를 백그라운드로 실행합니다.

```bash
nohup /rnd/puppet/bin/puppetserver foreground > /rnd/puppet/log/puppetserver/foreground.log 2>&1 &

# running 이 나오면 기동 완료 (보통 20초~1분)
until curl -sk https://localhost:8140/status/v1/simple; do sleep 5; done; echo
```

## 4. agent 등록 — pnode1, pnode2

```bash
/rnd/puppet/bin/puppet config set server pnode1.hadoop.puppet --section main   # pnode1 은 2번에서 이미 설정
/rnd/puppet/bin/puppet agent -t
```

`puppet agent -t` 종료 코드: `0` 변경 없음, `2` 변경 적용됨(정상), `4`/`6` 실패 포함

## 재시작 후

설정·인증서는 컨테이너에 남아 있으므로(`docker compose stop`/`start`) 1~2·4 는 다시 하지 않고 기동만 합니다.
`docker compose down` 하면 컨테이너와 함께 사라지므로 2번부터 다시 합니다.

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
