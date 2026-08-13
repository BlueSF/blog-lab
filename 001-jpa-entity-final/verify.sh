#!/usr/bin/env bash
#
# @Entity가 붙은 Kotlin 클래스의 바이트코드를 javap로 뜯어서
#   (1) ACC_FINAL 플래그가 있는지
#   (2) no-arg 생성자가 합성됐는지
# 를 확인한다.
#
# 사용법:
#   ./verify.sh                     # gradle.properties의 kotlinVersion으로 1회 검증
#   ./verify.sh --kotlin 2.2.20     # 특정 버전으로 1회 검증
#   ./verify.sh --compare           # 옛 버전 → 새 버전 연속 실행 후 비교표 출력
#   ./verify.sh --compare --old 2.1.21
#
set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$MODULE_DIR/.." && pwd)"
MODULE_NAME="$(basename "$MODULE_DIR")"
CLASS_DIR="$MODULE_DIR/build/classes/kotlin/main/lab/jpa"
PKG="lab.jpa"

# 관찰 대상. 구조가 같고 @Entity 유무만 다른 한 쌍이다.
ENTITY_CLASS="Order"
PLAIN_CLASS="OrderSummary"

# --compare에서 "before"로 쓸 기본 버전. all-open jpa 프리셋 자동 등록 이전 버전이어야 한다.
DEFAULT_OLD="2.2.20"

# 파일 맨 위 주석 블록(shebang 다음부터 첫 비주석 줄 전까지)을 그대로 도움말로 쓴다.
usage() {
    awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "${BASH_SOURCE[0]}"
    exit "${1:-0}"
}

die() { echo "error: $*" >&2; exit 1; }

# gradle.properties에 선언된 기본 Kotlin 버전
default_kotlin_version() {
    grep -E '^[[:space:]]*kotlinVersion[[:space:]]*=' "$ROOT_DIR/gradle.properties" \
        | head -1 | cut -d= -f2 | tr -d '[:space:]'
}

# ---------------------------------------------------------------- 빌드

compile_with() {
    local version="$1"
    local log
    log="$(mktemp)"
    printf '  컴파일 중 (Kotlin %s) ... ' "$version" >&2
    # --rerun-tasks: 버전만 바뀌고 소스는 그대로라 up-to-date로 건너뛰는 걸 막는다.
    if ( cd "$ROOT_DIR" && ./gradlew ":$MODULE_NAME:compileKotlin" \
            -PkotlinVersion="$version" --rerun-tasks -q ) >"$log" 2>&1; then
        echo "done" >&2
        rm -f "$log"
    else
        echo "FAILED" >&2
        cat "$log" >&2
        rm -f "$log"
        die "Kotlin $version 컴파일 실패"
    fi
    [[ -f "$CLASS_DIR/$ENTITY_CLASS.class" ]] || die "클래스 파일이 없다: $CLASS_DIR"
}

# ---------------------------------------------------------------- 관찰

# `javap -p`의 클래스 선언 줄. 예: "public final class lab.jpa.Order {"
class_decl() {
    javap -p "$CLASS_DIR/$1.class" \
        | grep -m1 -E '^(public |final |abstract |class )' \
        | sed 's/[[:space:]]*{[[:space:]]*$//'
}

# `javap -v`의 첫 flags: 줄 = 클래스 레벨 접근 플래그.
# (그 뒤에 나오는 flags:는 필드/메서드 것이라 -m1이 중요하다)
class_flags() {
    javap -v -p "$CLASS_DIR/$1.class" \
        | grep -m1 -E '^[[:space:]]*flags:' \
        | sed 's/^[[:space:]]*//'
}

has_acc_final() {
    if class_flags "$1" | grep -q 'ACC_FINAL'; then echo "있음"; else echo "없음"; fi
}

# 파라미터 없는 생성자. kotlin-noarg가 합성하면 여기 나타난다.
has_noarg_ctor() {
    if javap -p "$CLASS_DIR/$1.class" \
        | grep -qE "^[[:space:]]+(public |protected |private )?${PKG//./\\.}\.$1\(\);[[:space:]]*$"
    then echo "있음"; else echo "없음"; fi
}

# ---------------------------------------------------------------- 출력

report() {
    local version="$1"
    local e_decl p_decl e_final p_final e_noarg p_noarg

    e_decl="$(class_decl "$ENTITY_CLASS")"
    p_decl="$(class_decl "$PLAIN_CLASS")"
    e_final="$(has_acc_final "$ENTITY_CLASS")"
    p_final="$(has_acc_final "$PLAIN_CLASS")"
    e_noarg="$(has_noarg_ctor "$ENTITY_CLASS")"
    p_noarg="$(has_noarg_ctor "$PLAIN_CLASS")"

    echo
    echo "=== Kotlin $version ==="
    echo
    printf '[%-12s]  %-40s  ← ACC_FINAL %s\n' "$ENTITY_CLASS" "$e_decl" "$e_final"
    printf '[%-12s]  %-40s  ← ACC_FINAL %s\n' "$PLAIN_CLASS"  "$p_decl" "$p_final"
    echo
    printf '[%-12s]  no-arg 생성자: %s\n' "$ENTITY_CLASS" "$e_noarg"
    printf '[%-12s]  no-arg 생성자: %s\n' "$PLAIN_CLASS"  "$p_noarg"
    echo
    echo "  javap -v 원문:"
    printf '    %-12s : %s\n' "$ENTITY_CLASS" "$(class_flags "$ENTITY_CLASS")"
    printf '    %-12s : %s\n' "$PLAIN_CLASS"  "$(class_flags "$PLAIN_CLASS")"

    # --compare가 표를 만들 때 다시 javap를 돌리지 않도록 결과를 전역에 남긴다.
    LAST_E_FINAL="$e_final"; LAST_P_FINAL="$p_final"
    LAST_E_NOARG="$e_noarg"; LAST_P_NOARG="$p_noarg"
}

# ---------------------------------------------------------------- main

MODE="single"
KOTLIN_VERSION=""
OLD_VERSION="$DEFAULT_OLD"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --compare)      MODE="compare"; shift ;;
        --kotlin)       KOTLIN_VERSION="${2:-}"; [[ -n "$KOTLIN_VERSION" ]] || die "--kotlin 다음에 버전이 필요하다"; shift 2 ;;
        --old)          OLD_VERSION="${2:-}"; [[ -n "$OLD_VERSION" ]] || die "--old 다음에 버전이 필요하다"; shift 2 ;;
        -h|--help)      usage 0 ;;
        *)              die "알 수 없는 옵션: $1 (--help 참고)" ;;
    esac
done

command -v javap >/dev/null || die "javap가 PATH에 없다. JDK를 설치해라."
[[ -x "$ROOT_DIR/gradlew" ]] || die "$ROOT_DIR/gradlew 를 찾을 수 없다"

NEW_VERSION="${KOTLIN_VERSION:-$(default_kotlin_version)}"
[[ -n "$NEW_VERSION" ]] || die "kotlinVersion을 결정하지 못했다"

if [[ "$MODE" == "single" ]]; then
    compile_with "$NEW_VERSION"
    report "$NEW_VERSION"
    echo
    exit 0
fi

# --compare: 옛 버전 → 새 버전 순서로 두 번 컴파일한다.
compile_with "$OLD_VERSION"
report "$OLD_VERSION"
OLD_E_FINAL="$LAST_E_FINAL"; OLD_P_FINAL="$LAST_P_FINAL"
OLD_E_NOARG="$LAST_E_NOARG"; OLD_P_NOARG="$LAST_P_NOARG"

compile_with "$NEW_VERSION"
report "$NEW_VERSION"
NEW_E_FINAL="$LAST_E_FINAL"; NEW_P_FINAL="$LAST_P_FINAL"
NEW_E_NOARG="$LAST_E_NOARG"; NEW_P_NOARG="$LAST_P_NOARG"

# 표 라벨은 일부러 ASCII로 둔다. 한글은 터미널 표시 폭이 2인데 printf는 바이트로 세기 때문에
# 라벨에 한글을 섞으면 정렬이 깨진다. 값("있음"/"없음")은 폭이 서로 같아서 문제가 없고,
# 대신 값 컬럼만 폭 보정치(14 → 16바이트)를 적용한다.
row() { # row <label> <old> <new>
    printf '%-34s  %-16s %s\n' "$1" "$2" "$3"
}
label() { printf '%-15s : %s' "$1" "$2"; }

echo
echo "=== 비교: $OLD_VERSION vs $NEW_VERSION ==="
echo
printf '%-34s  %-14s %s\n' "" "Kotlin $OLD_VERSION" "Kotlin $NEW_VERSION"
printf '%-34s  %-14s %s\n' "----------------------------------" "--------------" "--------------"
row "$(label "$ENTITY_CLASS (@Entity)" 'ACC_FINAL')"   "$OLD_E_FINAL" "$NEW_E_FINAL"
row "$(label "$ENTITY_CLASS (@Entity)" 'no-arg ctor')" "$OLD_E_NOARG" "$NEW_E_NOARG"
row "$(label "$PLAIN_CLASS"            'ACC_FINAL')"   "$OLD_P_FINAL" "$NEW_P_FINAL"
row "$(label "$PLAIN_CLASS"            'no-arg ctor')" "$OLD_P_NOARG" "$NEW_P_NOARG"
echo

if [[ "$OLD_E_FINAL" == "있음" && "$NEW_E_FINAL" == "없음" ]]; then
    echo "→ $OLD_VERSION 에서는 @Entity가 final을 풀지 못했고, $NEW_VERSION 에서는 풀렸다."
    echo "  no-arg 생성자는 두 버전 모두 합성된다. 즉 이번에 바뀐 건 all-open 쪽뿐이다."
else
    echo "→ 두 버전의 ACC_FINAL 결과가 예상과 다르다. 버전 조합을 확인해라."
fi
echo
