#!/usr/bin/env bash
#
# 어노테이션이 하나도 없는 Java 클래스가 orm.xml만으로 매핑되는지 확인한다.
#
# 001이 바이트코드를 관찰해 "Kotlin에서는 @Entity를 지울 수 없다"를 보였다면,
# 여기서는 그 대조군을 실제 기동으로 확인한다. 매핑됐다는 주장은 결국
# INSERT가 나가고 다시 읽히는지로만 증명되기 때문이다.
#
# 사용법:
#   ./verify.sh              # 검증 실행
#   ./verify.sh --verbose    # Hibernate 부팅 로그까지 전부 출력
#
set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$MODULE_DIR/.." && pwd)"
MODULE_NAME="$(basename "$MODULE_DIR")"
SRC_FILE="$MODULE_DIR/src/main/java/lab/jpa/xmlonly/Order.java"

usage() {
    awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "${BASH_SOURCE[0]}"
    exit "${1:-0}"
}

die() { echo "error: $*" >&2; exit 1; }

VERBOSE=0
while [[ $# -gt 0 ]]; do
    case "$1" in
        --verbose)  VERBOSE=1; shift ;;
        -h|--help)  usage 0 ;;
        *)          die "알 수 없는 옵션: $1 (--help 참고)" ;;
    esac
done

[[ -x "$ROOT_DIR/gradlew" ]] || die "$ROOT_DIR/gradlew 를 찾을 수 없다"

# 소스에 JPA import나 어노테이션이 섞여 들어가면 검증 전제가 조용히 깨진다.
# 런타임 어노테이션 개수는 Main이 다시 확인하지만, 여기서 먼저 걸러 실패 원인을 분명히 한다.
# 주석에 "jakarta.persistence"라는 단어가 나오는 것은 정상이므로 import 줄만 본다.
echo "=== 소스 확인 ==="
if grep -nE '^[[:space:]]*import[[:space:]]+jakarta\.persistence' "$SRC_FILE" >&2; then
    die "Order.java에 jakarta.persistence import가 있다. 이 모듈의 전제가 깨졌다."
fi
if grep -nE '^[[:space:]]*@' "$SRC_FILE" >&2; then
    die "Order.java에 어노테이션이 있다. 이 모듈의 전제가 깨졌다."
fi
echo "  jakarta.persistence import: 없음"
echo "  어노테이션: 없음"
echo

echo "=== 실행 ==="
OUT="$(mktemp)"
trap 'rm -f "$OUT"' EXIT

if ! ( cd "$ROOT_DIR" && ./gradlew ":$MODULE_NAME:run" -q ) >"$OUT" 2>&1; then
    cat "$OUT" >&2
    die "실행 실패"
fi

if [[ "$VERBOSE" == "1" ]]; then
    cat "$OUT"
else
    # Hibernate/H2 부팅 로그를 걷어내고 Main이 찍은 것만 남긴다.
    grep -E '^\[[0-9]\]|^→|^$' "$OUT" | cat -s
fi
