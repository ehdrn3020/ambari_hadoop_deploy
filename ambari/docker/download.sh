#!/usr/bin/env bash
# download.sh - Ambari 3.0.0 (Rocky 9) RPM 다운로드 + 설치 (Dockerfile 빌드 중 실행)
set -euo pipefail
URL=${AMBARI_URL:-https://www.apache-ambari.com/dist/ambari/3.0.0/rocky9/}

# -r -np: URL 아래만 재귀, -nd: 폴더 없이 현재 위치에 저장, -A: RPM 만 받음
cd /tmp/ambari
wget -nv -r -np -nd -e robots=off -A '*.rpm' --tries=3 --timeout=60 "$URL" || echo "wget exit=$?"

# RPM 파일을 직접 설치 (나머지 의존성은 Rocky 기본 repo 에서 자동 설치)
dnf -y install ./ambari-server-*.rpm ./ambari-agent-*.rpm
