# Bigtop 스모크 테스트

Apache Bigtop의 `bigtop-tests/smoke-tests`에서 필요한 테스트 케이스만 골라 기존 클러스터에 실행하고, 결과를 확인하는 방법입니다.

## 목차
- [언제 쓰면 좋은가](#언제-쓰면-좋은가)
- [1. 소스 받기](#1-소스-받기)
- [2. 환경 변수 설정](#2-환경-변수-설정)
- [3. 실행할 테스트 케이스 지정](#3-실행할-테스트-케이스-지정)
- [4. 실행](#4-실행)
- [5. 결과 확인](#5-결과-확인)
- [6. 원복](#6-원복)

---

## 언제 쓰면 좋은가

Bigtop 스모크 테스트는 원래 클러스터를 한 번 점검하는 도구가 아닙니다. **배포판을 만드는 쪽에서 같은 검증을 반복하는 도구**입니다(추정 포함). 아래 경우에 특히 쓸모가 있습니다.

| 경우 | 설명 |
|---|---|
| 회귀 테스트 | 버전을 올리거나 패키지를 새로 빌드할 때마다 수십 개 검사를 같은 기준으로 자동 실행하고 리포트를 남깁니다. Bigtop 프로젝트 자체가 이렇게 씁니다. |
| 여러 컴포넌트 일괄 검증 | Hive, Spark, HBase, Kafka처럼 손으로 매번 확인하기 번거로운 조합을 같은 틀로 돌립니다. |
| 여러 환경 반복 검증 | 같은 검사를 여러 클러스터나 환경에서 똑같이 반복합니다. |

## 1. 소스 받기

```bash
git clone https://github.com/apache/bigtop.git
cd bigtop
```

## 2. 환경 변수 설정

값은 실행할 서버의 실제 경로로 바꿉니다.

```bash
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk     # 실제 JDK 경로
export HADOOP_HOME=<Hadoop 설치 경로>
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop    # 실제 설정 디렉터리
export PATH=$HADOOP_HOME/bin:$PATH
```

## 3. 실행할 테스트 케이스 지정

테스트 목록은 모듈(`hdfs`, `yarn` 등)마다 `build.gradle`의 `tests_to_include()`에 있습니다. 아래에서는 실행할 모듈을 `M` 변수로 지정합니다.

```bash
M=yarn    # 실행할 모듈: hdfs, yarn, ...

# 원본 백업
cp bigtop-tests/smoke-tests/$M/build.gradle bigtop-tests/smoke-tests/$M/build.gradle.orig

# 실행할 케이스만 남기도록 수정
vi bigtop-tests/smoke-tests/$M/build.gradle
```

수정 예시:

```groovy
def tests_to_include() {
  return [
      "TestLs.groovy",     // hdfs 모듈: hdfs dfs -ls
      "TestNode.groovy",   // yarn 모듈: yarn node --list
  ];
}
```

## 4. 실행

```bash
./gradlew --stop
./gradlew bigtop-tests:smoke-tests:$M:test -Psmoke.tests --tests '*TestNode'
```

`--tests`에는 실행할 테스트 클래스 이름 패턴을 넣습니다.

## 5. 결과 확인

```bash
X=bigtop-tests/smoke-tests/$M/build/test-results/test/TEST-org.apache.bigtop.itest.hadoop.yarn.TestNode.xml
```

| 확인할 것 | 명령 |
|---|---|
| 요약 (테스트 수 / 실패 / 에러 / 건너뜀 / 소요 시간) | `grep -o '<testsuite [^>]*' $X \| grep -oE '(tests\|failures\|errors\|skipped\|time)="[^"]*"'` |
| 테스트별 결과 | `grep -o '<testcase [^>]*' $X` |
| 테스트가 실행한 명령의 출력 | `sed -n '/<system-out>/,/<\/system-err>/p' $X \| head -40` |
| HTML 리포트 | `bigtop-tests/smoke-tests/$M/build/reports/tests/test/index.html` |

## 6. 원복

```bash
mv bigtop-tests/smoke-tests/$M/build.gradle.orig bigtop-tests/smoke-tests/$M/build.gradle
```
