# Rocky Linux 9 + sshd + Java 8/11/17 (systemd 없음: 각 컴포넌트는 bin 스크립트로 직접 실행)
FROM rockylinux/rockylinux:9

RUN dnf -y install --allowerasing \
      openssh-server openssh-clients sudo \
      which hostname procps-ng iproute nmap-ncat curl wget tar unzip python3 \
      java-1.8.0-openjdk-devel java-11-openjdk-devel java-17-openjdk-devel \
 && dnf clean all

# 기본 Java 는 8 (Bigtop 3.x BOM 기준). Ambari 3.0 server 는 17 을 따로 지정해서 사용
# Bigtop 컴포넌트를 11/17 로 돌려 보려면 Bigtop 설치 후 /etc/default/bigtop-utils 에 지정하고 프로세스 재시작
#   export JAVA_HOME=/usr/lib/jvm/java-11-openjdk    (또는 java-17-openjdk, java-1.8.0-openjdk)
RUN alternatives --set java  "$(ls -d /usr/lib/jvm/java-1.8.0-openjdk-*/jre/bin/java)" \
 && alternatives --set javac "$(ls -d /usr/lib/jvm/java-1.8.0-openjdk-*/bin/javac)"

# 노드 간 root SSH (로컬 테스트 전용: 같은 이미지라 모든 노드가 같은 키를 공유)
RUN ssh-keygen -A \
 && mkdir -p /root/.ssh && chmod 700 /root/.ssh \
 && ssh-keygen -q -t rsa -N "" -f /root/.ssh/id_rsa \
 && cp /root/.ssh/id_rsa.pub /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys \
 && printf 'Host *\n  StrictHostKeyChecking no\n  UserKnownHostsFile /dev/null\n  LogLevel ERROR\n' > /root/.ssh/config

# 컨테이너 메인 프로세스는 sshd (포그라운드). 나머지는 docker exec 로 들어가 bin 으로 실행
CMD ["/usr/sbin/sshd", "-D", "-e"]
