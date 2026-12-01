#!/usr/bin/env bash
# 01_check_env.sh - Bigtop 3.6.0 단일 노드 설치 전 점검 (읽기 전용)
REPO=http://repos.bigtop.apache.org/releases/3.6.0/rockylinux/9/x86_64/repodata/repomd.xml

echo "== OS";            grep PRETTY_NAME /etc/os-release
echo "== CPU / 메모리";  echo "  $(nproc) core / $(free -g | awk '/Mem/{print $2}') GB"
echo "== sudo";          sudo -n true 2>/dev/null && echo "  OK" || echo "  비밀번호 필요 또는 권한 없음"
echo "== repo (200=OK)"; curl -s -o /dev/null -w "  %{http_code}\n" --max-time 10 $REPO
echo "== 디스크";        df -h /usr /var | tail -n +2
echo "== hostname";      hostname -f; getent hosts "$(hostname -f)" || echo "  /etc/hosts 또는 DNS 에 없음"
echo "== 사용 중 포트 (비어 있어야 함)"
ss -ltn | grep -E ':(2181|8020|9870|8088|8042|19888|9083|10000|16000|16010|16020)\s' || echo "  없음"
