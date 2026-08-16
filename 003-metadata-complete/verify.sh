#!/usr/bin/env bash
#
# metadata-complete="true"가 무엇을 무시시키고 무엇을 채워주지 않는지 확인한다.
#
# 세 시나리오를 같은 클래스로 돌린다. 소스는 바뀌지 않고 orm.xml만 바뀐다.
#   A. metadata-complete 없음        + XML에 <transient> 없음  → 기동 성공
#   B. metadata-complete="true"      + XML에 <transient> 없음  → 기동 실패
#   C. metadata-complete="true"      + XML에 <transient> 있음  → 기동 성공
#
# B가 이 모듈의 요점이다. metadata-complete는 어노테이션을 무시시킬 뿐,
# XML에 빠진 선언을 대신 채워주지 않는다.
#
# 사용법:
#   ./verify.sh              # 검증 실행
#   ./verify.sh --verbose    # Hibernate 부팅 로그까지 전부 출력
#
set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$MODULE_DIR/.." && pwd)"
MODULE_NAME="$(basename "$MODULE_DIR")"
XML_DIR="$MODULE_DIR/src/main/resources/META-INF"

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

# 세 XML의 차이가 정말 두 곳뿐인지 먼저 보여준다.
# 이게 어긋나면 결과 차이를 metadata-complete 탓으로 돌릴 수 없다.
echo "=== 세 XML의 차이 ==="
for f in orm-a-annotations-win orm-b-complete-missing orm-c-complete-declared; do
    # 값을 "있음"/"없음"으로 통일한다. printf는 폭을 바이트로 세므로
    # 한글과 ASCII를 섞으면(예: "true" vs "없음") 열이 어긋난다.
    mc="없음"
    tr="없음"
    grep -q 'metadata-complete="true"' "$XML_DIR/$f.xml" && mc='있음'
    grep -q '<transient ' "$XML_DIR/$f.xml" && tr='있음'
    printf '  %-28s metadata-complete: %-8s <transient>: %s\n' "$f" "$mc" "$tr"
done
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
    grep -E '^\[기동|^ {12}[^ ]|^→|^  B와' "$OUT" | cat -s
fi
