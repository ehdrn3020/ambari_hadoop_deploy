#!/usr/bin/env bash
# download.sh - Ambari 3.0.0 (Rocky 9) RPM 다운로드 + 로컬 repo 생성
#   Dockerfile 빌드 중 실행: RUN bash /tmp/ambari/download.sh
#   이후 Dockerfile 에서 dnf install ambari-server ambari-agent
set -euo pipefail

AMBARI_VERSION=${AMBARI_VERSION:-3.0.0}
AMBARI_URL=${AMBARI_URL:-https://www.apache-ambari.com/dist/ambari/${AMBARI_VERSION}/rocky9/}
REPO_DIR=${REPO_DIR:-/opt/ambari-repo}

mkdir -p "$REPO_DIR" && cd "$REPO_DIR"

# 1) RPM 다운로드 (Ambari Download 페이지 안내 방식)
#    -r -np : 하위 폴더만 재귀, 상위로 올라가지 않음
#    -nH --cut-dirs=4 : 호스트명과 dist/ambari/3.0.0/rocky9 경로를 빼고 REPO_DIR 에 바로 저장
echo "== 다운로드: $AMBARI_URL"
wget -q -r -np -nH --cut-dirs=4 -e robots=off \
     --reject 'index.html*' --tries=3 --timeout=60 "$AMBARI_URL"

# 2) 받은 RPM 확인 (없으면 빌드 실패로 중단)
find . -name '*.rpm' | sort
[ -n "$(find . -name '*.rpm' -print -quit)" ] || { echo "RPM 없음: $AMBARI_URL" >&2; exit 1; }

# 3) 로컬 repo 메타데이터 생성 + 등록
createrepo_c -q "$REPO_DIR"
cat > /etc/yum.repos.d/ambari.repo <<EOF
[ambari-${AMBARI_VERSION}]
name=Apache Ambari ${AMBARI_VERSION} (local)
baseurl=file://${REPO_DIR}
enabled=1
gpgcheck=0
EOF

dnf -q makecache --repo "ambari-${AMBARI_VERSION}"
dnf list --repo "ambari-${AMBARI_VERSION}" 'ambari-*'
