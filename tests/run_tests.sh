#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_DIR="${ROOT_DIR}/ansible/roles/jenkins/files/scripts"
IMAGES_DIR="${ROOT_DIR}/images"

TMP_ROOT="$(mktemp -d)"
CLEANUP_IMAGES=()
cleanup() {
    rm -rf "$TMP_ROOT"
    if [[ ${#CLEANUP_IMAGES[@]} -gt 0 ]] && command -v docker >/dev/null 2>&1; then
        docker rmi -f "${CLEANUP_IMAGES[@]}" >/dev/null 2>&1 || true
    fi
}
trap cleanup EXIT

PASS=0
FAIL=0

assert_eq() {
    local actual="$1"
    local expected="$2"
    local label="$3"
    if [[ "$actual" == "$expected" ]]; then
        echo "  [PASS] ${label}"
        PASS=$((PASS + 1))
    else
        echo "  [FAIL] ${label}: expected '${expected}', got '${actual}'" >&2
        FAIL=$((FAIL + 1))
    fi
}

assert_contains() {
    local haystack="$1"
    local needle="$2"
    local label="$3"
    if printf '%s' "$haystack" | grep -Fq -- "$needle"; then
        echo "  [PASS] ${label}"
        PASS=$((PASS + 1))
    else
        echo "  [FAIL] ${label}: expected output to contain '${needle}'" >&2
        FAIL=$((FAIL + 1))
    fi
}

assert_not_contains() {
    local haystack="$1"
    local needle="$2"
    local label="$3"
    if ! printf '%s' "$haystack" | grep -Fq -- "$needle"; then
        echo "  [PASS] ${label}"
        PASS=$((PASS + 1))
    else
        echo "  [FAIL] ${label}: expected output NOT to contain '${needle}'" >&2
        FAIL=$((FAIL + 1))
    fi
}

assert_fails() {
    local label="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        echo "  [FAIL] ${label}: expected command to fail" >&2
        FAIL=$((FAIL + 1))
    else
        echo "  [PASS] ${label}"
        PASS=$((PASS + 1))
    fi
}

echo "=== 1. Language detection tests (detect_language.sh) ==="

mkdir -p "${TMP_ROOT}/det-c/app"
touch "${TMP_ROOT}/det-c/Makefile"
assert_eq "$("${SCRIPTS_DIR}/detect_language.sh" "${TMP_ROOT}/det-c")" "c" "Detects C via Makefile"

mkdir -p "${TMP_ROOT}/det-java/app"
touch "${TMP_ROOT}/det-java/app/pom.xml"
assert_eq "$("${SCRIPTS_DIR}/detect_language.sh" "${TMP_ROOT}/det-java")" "java" "Detects Java via app/pom.xml"

mkdir -p "${TMP_ROOT}/det-js/app"
touch "${TMP_ROOT}/det-js/package.json"
assert_eq "$("${SCRIPTS_DIR}/detect_language.sh" "${TMP_ROOT}/det-js")" "javascript" "Detects JavaScript via package.json"

mkdir -p "${TMP_ROOT}/det-py/app"
touch "${TMP_ROOT}/det-py/requirements.txt"
assert_eq "$("${SCRIPTS_DIR}/detect_language.sh" "${TMP_ROOT}/det-py")" "python" "Detects Python via requirements.txt"

mkdir -p "${TMP_ROOT}/det-bf/app"
touch "${TMP_ROOT}/det-bf/app/main.bf"
assert_eq "$("${SCRIPTS_DIR}/detect_language.sh" "${TMP_ROOT}/det-bf")" "befunge" "Detects Befunge via single app/main.bf"

mkdir -p "${TMP_ROOT}/det-bf-extra/app"
touch "${TMP_ROOT}/det-bf-extra/app/main.bf" "${TMP_ROOT}/det-bf-extra/app/extra.txt"
assert_fails "Rejects Befunge when extra files exist in app/" "${SCRIPTS_DIR}/detect_language.sh" "${TMP_ROOT}/det-bf-extra"

mkdir -p "${TMP_ROOT}/det-empty"
assert_fails "Rejects empty directory" "${SCRIPTS_DIR}/detect_language.sh" "${TMP_ROOT}/det-empty"

mkdir -p "${TMP_ROOT}/det-multi"
touch "${TMP_ROOT}/det-multi/Makefile" "${TMP_ROOT}/det-multi/package.json"
assert_fails "Rejects multi-language directory" "${SCRIPTS_DIR}/detect_language.sh" "${TMP_ROOT}/det-multi"

echo ""
echo "=== 2. Kubernetes / Helm manifest rendering tests (deploy_image.sh) ==="

mkdir -p "${TMP_ROOT}/dep-none"
out_none="$(WHANOS_RENDER_ONLY=1 "${SCRIPTS_DIR}/deploy_image.sh" python myapp "${TMP_ROOT}/dep-none")"
assert_contains "$out_none" "skipping Kubernetes deployment" "Skips deployment when whanos.yml is missing"

mkdir -p "${TMP_ROOT}/dep-empty"
printf 'metadata:\n  name: demo\n' > "${TMP_ROOT}/dep-empty/whanos.yml"
out_empty="$(WHANOS_RENDER_ONLY=1 "${SCRIPTS_DIR}/deploy_image.sh" python myapp "${TMP_ROOT}/dep-empty")"
assert_contains "$out_empty" "skipping Kubernetes deployment" "Skips deployment when deployment section is absent"

mkdir -p "${TMP_ROOT}/dep-full"
cat > "${TMP_ROOT}/dep-full/whanos.yml" << 'EOF'
deployment:
  replicas: 3
  resources:
    limits:
      memory: "512Mi"
      cpu: "500m"
    requests:
      memory: "128Mi"
      cpu: "100m"
  ports:
    - 8080
    - 9090
EOF
out_full="$(WHANOS_RENDER_ONLY=1 "${SCRIPTS_DIR}/deploy_image.sh" python music "${TMP_ROOT}/dep-full")"
assert_contains "$out_full" "name: music" "Preserves project name ending in 'c' (regression check)"
assert_contains "$out_full" "image: \"localhost:5000/whanos/whanos-music-python:latest\"" "Renders expected image repository"
assert_contains "$out_full" "replicas: 3" "Applies replicas from whanos.yml"
assert_contains "$out_full" "memory: 512Mi" "Applies resource limits from whanos.yml"
assert_contains "$out_full" "containerPort: 8080" "Renders first container port"
assert_contains "$out_full" "containerPort: 9090" "Renders second container port"
assert_contains "$out_full" "kind: Service" "Creates LoadBalancer Service when ports are declared"

if command -v kubeconform >/dev/null 2>&1; then
    if printf '%s\n' "$out_full" | kubeconform -strict -summary >/dev/null; then
        echo "  [PASS] Rendered Deployment + Service pass kubeconform -strict"
        PASS=$((PASS + 1))
    else
        echo "  [FAIL] Rendered Deployment + Service failed kubeconform" >&2
        FAIL=$((FAIL + 1))
    fi
fi

mkdir -p "${TMP_ROOT}/dep-noports"
cat > "${TMP_ROOT}/dep-noports/whanos.yml" << 'EOF'
deployment:
  replicas: 1
EOF
out_noports="$(WHANOS_RENDER_ONLY=1 "${SCRIPTS_DIR}/deploy_image.sh" python worker "${TMP_ROOT}/dep-noports")"
assert_contains "$out_noports" "kind: Deployment" "Renders Deployment without ports"
assert_not_contains "$out_noports" "kind: Service" "Omits Service when no ports are specified"

if command -v kubeconform >/dev/null 2>&1; then
    if printf '%s\n' "$out_noports" | kubeconform -strict -summary >/dev/null; then
        echo "  [PASS] Rendered Deployment without ports passes kubeconform -strict"
        PASS=$((PASS + 1))
    else
        echo "  [FAIL] Rendered Deployment without ports failed kubeconform" >&2
        FAIL=$((FAIL + 1))
    fi
fi

if [[ "${1:-}" != "--skip-docker" ]] && command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    echo ""
    echo "=== 3. Docker image build & run tests (all 5 languages: base + standalone) ==="

    # --- C ---
    mkdir -p "${TMP_ROOT}/app-c/app"
    cat > "${TMP_ROOT}/app-c/app/main.c" << 'EOF'
#include <stdio.h>
int main(void) {
    printf("hello-c\n");
    return 0;
}
EOF
    cat > "${TMP_ROOT}/app-c/Makefile" << 'EOF'
all:
	gcc -O2 app/main.c -o compiled-app
EOF
    docker build -q -t whanos-c - < "${IMAGES_DIR}/c/Dockerfile.base" >/dev/null
    CLEANUP_IMAGES+=("whanos-c")
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" c sample-c "${TMP_ROOT}/app-c" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-c-c")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-c-c)" "hello-c" "C standalone image runs"
    assert_eq "$(docker run --rm --entrypoint sh localhost:5000/whanos/whanos-sample-c-c -c 'ls -A /app')" "compiled-app" "C standalone removes source files"

    cp -R "${TMP_ROOT}/app-c" "${TMP_ROOT}/app-c-custom"
    printf 'FROM whanos-c\n' > "${TMP_ROOT}/app-c-custom/Dockerfile"
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" c sample-c-base "${TMP_ROOT}/app-c-custom" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-c-base-c")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-c-base-c)" "hello-c" "C custom Dockerfile FROM whanos-c runs"

    # --- Python ---
    mkdir -p "${TMP_ROOT}/app-py/app"
    : > "${TMP_ROOT}/app-py/requirements.txt"
    printf 'print("hello-python")\n' > "${TMP_ROOT}/app-py/app/__main__.py"
    docker build -q -t whanos-python - < "${IMAGES_DIR}/python/Dockerfile.base" >/dev/null
    CLEANUP_IMAGES+=("whanos-python")
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" python sample-py "${TMP_ROOT}/app-py" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-py-python")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-py-python)" "hello-python" "Python standalone image runs"

    cp -R "${TMP_ROOT}/app-py" "${TMP_ROOT}/app-py-custom"
    printf 'FROM whanos-python\n' > "${TMP_ROOT}/app-py-custom/Dockerfile"
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" python sample-py-base "${TMP_ROOT}/app-py-custom" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-py-base-python")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-py-base-python)" "hello-python" "Python custom Dockerfile FROM whanos-python runs"

    # --- JavaScript ---
    mkdir -p "${TMP_ROOT}/app-js/app"
    cat > "${TMP_ROOT}/app-js/package.json" << 'EOF'
{
  "name": "sample-js",
  "version": "1.0.0",
  "main": "app/index.js"
}
EOF
    printf 'console.log("hello-js");\n' > "${TMP_ROOT}/app-js/app/index.js"
    docker build -q -t whanos-javascript - < "${IMAGES_DIR}/javascript/Dockerfile.base" >/dev/null
    CLEANUP_IMAGES+=("whanos-javascript")
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" javascript sample-js "${TMP_ROOT}/app-js" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-js-javascript")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-js-javascript)" "hello-js" "JavaScript standalone image runs"

    cp -R "${TMP_ROOT}/app-js" "${TMP_ROOT}/app-js-custom"
    printf 'FROM whanos-javascript\n' > "${TMP_ROOT}/app-js-custom/Dockerfile"
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" javascript sample-js-base "${TMP_ROOT}/app-js-custom" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-js-base-javascript")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-js-base-javascript)" "hello-js" "JavaScript custom Dockerfile FROM whanos-javascript runs"

    # --- Befunge ---
    mkdir -p "${TMP_ROOT}/app-bf/app"
    printf '>"fb-olleh">:#,_@\n' > "${TMP_ROOT}/app-bf/app/main.bf"
    docker build -q -t whanos-befunge - < "${IMAGES_DIR}/befunge/Dockerfile.base" >/dev/null
    CLEANUP_IMAGES+=("whanos-befunge")
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" befunge sample-bf "${TMP_ROOT}/app-bf" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-bf-befunge")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-bf-befunge)" "hello-bf" "Befunge standalone image runs"

    cp -R "${TMP_ROOT}/app-bf" "${TMP_ROOT}/app-bf-custom"
    printf 'FROM whanos-befunge\n' > "${TMP_ROOT}/app-bf-custom/Dockerfile"
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" befunge sample-bf-base "${TMP_ROOT}/app-bf-custom" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-bf-base-befunge")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-bf-base-befunge)" "hello-bf" "Befunge custom Dockerfile FROM whanos-befunge runs"

    # --- Java ---
    mkdir -p "${TMP_ROOT}/app-java/app/src/main/java"
    cat > "${TMP_ROOT}/app-java/app/pom.xml" << 'EOF'
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>com.whanos</groupId>
  <artifactId>sample</artifactId>
  <version>1.0.0</version>
  <properties>
    <maven.compiler.source>21</maven.compiler.source>
    <maven.compiler.target>21</maven.compiler.target>
  </properties>
  <build>
    <finalName>app</finalName>
    <plugins>
      <plugin>
        <groupId>org.apache.maven.plugins</groupId>
        <artifactId>maven-jar-plugin</artifactId>
        <version>3.3.0</version>
        <configuration>
          <archive>
            <manifest>
              <mainClass>Main</mainClass>
            </manifest>
          </archive>
        </configuration>
      </plugin>
    </plugins>
  </build>
</project>
EOF
    cat > "${TMP_ROOT}/app-java/app/src/main/java/Main.java" << 'EOF'
public class Main {
    public static void main(String[] args) {
        System.out.println("hello-java");
    }
}
EOF
    docker build -q -t whanos-java - < "${IMAGES_DIR}/java/Dockerfile.base" >/dev/null
    CLEANUP_IMAGES+=("whanos-java")
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" java sample-java "${TMP_ROOT}/app-java" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-java-java")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-java-java)" "hello-java" "Java standalone image runs"
    assert_eq "$(docker run --rm --entrypoint sh localhost:5000/whanos/whanos-sample-java-java -c 'ls -A /app')" "app.jar" "Java standalone leaves only app.jar"

    cp -R "${TMP_ROOT}/app-java" "${TMP_ROOT}/app-java-custom"
    printf 'FROM whanos-java\n' > "${TMP_ROOT}/app-java-custom/Dockerfile"
    WHANOS_DIR="$ROOT_DIR" WHANOS_SKIP_PUSH=1 "${SCRIPTS_DIR}/build_image.sh" java sample-java-base "${TMP_ROOT}/app-java-custom" >/dev/null
    CLEANUP_IMAGES+=("localhost:5000/whanos/whanos-sample-java-base-java")
    assert_eq "$(docker run --rm localhost:5000/whanos/whanos-sample-java-base-java)" "hello-java" "Java custom Dockerfile FROM whanos-java runs"
else
    echo ""
    echo "=== 3. Docker tests skipped ==="
fi

echo ""
echo "Summary: ${PASS} passed, ${FAIL} failed"
[[ "$FAIL" -eq 0 ]]
