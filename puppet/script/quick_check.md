# OpenVox (Puppet) 8 기동 확인 가이드

`docker compose up -d` 후 puppetserver 와 agent 를 실행하고, manifest 가 두 노드에 적용되는지 확인합니다.

## 1. 컨테이너 기동

```powershell
cd C:\Users\dgkang\DevProject\ambari_hadoop_deploy\puppet\docker
docker compose up -d --build      # Dockerfile 을 고쳤을 때만 --build
docker compose ps                 # pnode1, pnode2 가 Up 이어야 함
```

## 2. 설치 확인 — pnode1, pnode2

```bash
puppet --version                         # 8.34.0
puppetserver --version                   # puppetserver version: 8.19.0
grep ^JAVA_ARGS /etc/sysconfig/puppetserver   # -Xms512m -Xmx1g
find -L /rnd/puppet -maxdepth 1 -type l  # 깨진 링크 (출력 없으면 정상)
```

## 3. server 기동 + agent 등록

[manual_install.md](manual_install.md) 의 2~4번을 실행합니다.

| 노드 | 실행 |
|---|---|
| pnode1 | 2. 초기 설정 → 3. puppetserver 기동 → 4. `puppet agent -t` |
| pnode2 | 4. `puppet config set server ...` → `puppet agent -t` |

## 4. 상태 확인 — pnode1

```bash
curl -sk https://localhost:8140/status/v1/simple; echo   # running
ps -ef | grep [p]uppet-server-release.jar                 # server 프로세스
puppetserver ca list --all                                # Signed 에 pnode1, pnode2 두 개
```

## 5. manifest 적용 확인

pnode1 에서 테스트 manifest 작성

```bash
cat > /etc/puppetlabs/code/environments/production/manifests/site.pp << 'EOF'
node default {
  file { '/tmp/puppet_hello':
    content => "managed by puppet\n",
  }
}
EOF
```

pnode1, pnode2 에서 적용

```bash
puppet agent -t; echo "exit=$?"    # 처음엔 exit=2 (변경 적용됨), 다시 실행하면 exit=0
cat /tmp/puppet_hello              # managed by puppet
```

## 6. 정리

```powershell
docker compose stop        # 멈춤 (설정·인증서 유지, start 후 puppetserver 만 다시 기동)
docker compose down        # 삭제 (설정·인증서 모두 사라짐)
```
