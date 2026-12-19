# Rocky Linux 9 + OpenVox(Puppet 커뮤니티 포크) server/agent (systemd 없음: bin 으로 직접 실행)
FROM rockylinux/rockylinux:9

# 사내 SSL 검사 인증서 신뢰 (프로젝트 루트 .env/*.cer, compose 의 additional_contexts: certs)
COPY --from=certs *.cer /etc/pki/ca-trust/source/anchors/
RUN update-ca-trust

RUN dnf -y install which hostname procps-ng iproute nmap-ncat wget \
    java-1.8.0-openjdk-devel java-11-openjdk-devel java-17-openjdk-devel \
 && dnf clean all

# OpenVox 저장소 등록 → 버전 고정으로 설치 (의존성은 dnf 가 자동 해결)
RUN dnf -y install https://yum.voxpupuli.org/openvox8-release-el-9.noarch.rpm \
 && dnf -y install openvox-agent-8.34.0 openvox-server-8.19.0 \
 && dnf clean all

ENV PATH=/opt/puppetlabs/bin:$PATH

# puppetserver 기본 힙 2g → 로컬 테스트용으로 축소
# Java 8/11/17 이 함께 있어 /usr/bin/java 가 바뀔 수 있으므로 puppetserver 는 Java 17 경로로 고정
RUN sed -i -e 's/-Xms2g -Xmx2g/-Xms512m -Xmx1g/' \
           -e 's|^JAVA_BIN=.*|JAVA_BIN="/usr/lib/jvm/java-17-openjdk/bin/java"|' /etc/sysconfig/puppetserver

# Puppet 은 원래 경로에 그대로 두고, /rnd/puppet 아래에 바로가기 링크만 모음
RUN mkdir -p /rnd/puppet \
 && ln -s /opt/puppetlabs/bin            /rnd/puppet/bin \
 && ln -s /etc/puppetlabs/puppet         /rnd/puppet/conf \
 && ln -s /etc/puppetlabs/puppetserver   /rnd/puppet/server \
 && ln -s /etc/puppetlabs/code           /rnd/puppet/code \
 && ln -s /var/log/puppetlabs            /rnd/puppet/log

# 컨테이너 유지용 포그라운드 프로세스 (Puppet 기동은 script/manual_install.md 참고)
CMD ["sleep", "infinity"]
