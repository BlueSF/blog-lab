// 루트는 공통 설정만 둔다.
// 각 모듈은 독립 실행 가능해야 하므로, 여기서 subprojects에 플러그인을 강제로 적용하지 않는다.
// 모듈이 필요한 것은 모듈의 build.gradle.kts에서 직접 선언한다.

tasks.register("modules") {
    group = "help"
    description = "등록된 검증 모듈 목록을 출력한다"
    val names = subprojects.map { it.name }.sorted()
    doLast {
        println("blog-lab modules:")
        names.forEach { println("  - $it") }
    }
}
