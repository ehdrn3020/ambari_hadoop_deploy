# Rocky Linux 9 + Java 8/11/17 + Ambari 3.0.0 (systemd 없음: 각 컴포넌트는 bin 스크립트로 직접 실행)
FROM rockylinux/rockylinux:9

# SSL 검사 인증서 신뢰 (프로젝트 루트 .env/*.cer, compose 의 additional_contexts: certs)
COPY --from=certs *.cer /etc/pki/ca-trust/source/anchors/
RUN update-ca-trust

RUN dnf -y install --allowerasing \
      sudo \
      which hostname procps-ng iproute nmap-ncat curl wget tar unzip python3 \
      java-1.8.0-openjdk-devel java-11-openjdk-devel java-17-openjdk-devel \
      python3-distro python3-psycopg2 postgresql-server postgresql-jdbc \
 && dnf clean all

# PostgreSQL 소켓 디렉터리: 기본 경로 /run/postgresql 을 /rnd/postgresql 로 링크
RUN mkdir -p /rnd/postgresql && chown postgres:postgres /rnd/postgresql \
 && ln -s /rnd/postgresql /run/postgresql

# 기본 Java 는 8 (Bigtop 3.x BOM 기준). Ambari 3.0 server 는 17 을 따로 지정해서 사용
RUN alternatives --set java  "$(ls -d /usr/lib/jvm/java-1.8.0-openjdk-*/jre/bin/java)" \
 && alternatives --set javac "$(ls -d /usr/lib/jvm/java-1.8.0-openjdk-*/bin/javac)"

# Ambari 3.0.0 설치: 빌드 중 RPM 다운로드 → 직접 설치 → 받은 RPM 삭제
COPY ambari/download.sh /tmp/ambari/download.sh
RUN bash /tmp/ambari/download.sh && rm -rf /tmp/ambari && dnf clean all

# Ambari 는 원래 경로에 그대로 두고, /rnd/ambari 아래에 바로가기 링크만 모음
RUN mkdir -p /rnd/ambari/server /rnd/ambari/agent /var/log/ambari-server /var/log/ambari-agent \
 && ln -s /etc/ambari-server/conf /rnd/ambari/server/conf \
 && ln -s /var/log/ambari-server  /rnd/ambari/server/log \
 && ln -s /var/lib/ambari-server  /rnd/ambari/server/lib \
 && ln -s /etc/ambari-agent/conf  /rnd/ambari/agent/conf \
 && ln -s /var/log/ambari-agent   /rnd/ambari/agent/log \
 && ln -s /var/lib/ambari-agent   /rnd/ambari/agent/lib \
 && ln -s /usr/lib/ambari-server  /rnd/ambari/server/usr \
 && ln -s /usr/lib/ambari-agent   /rnd/ambari/agent/usr \
 && mkdir -p /rnd/ambari/bin \
 && ln -s /usr/sbin/ambari-server /rnd/ambari/bin/ambari-server \
 && ln -s /usr/sbin/ambari-agent  /rnd/ambari/bin/ambari-agent

# 컨테이너 시작 시 AMBARI_ROLE 에 따라 Ambari 기동 후 포그라운드 대기
#   (entrypoint 를 고쳐도 위의 다운로드 단계는 캐시를 그대로 씀)
COPY ambari/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh
CMD ["/usr/local/bin/entrypoint.sh"]
