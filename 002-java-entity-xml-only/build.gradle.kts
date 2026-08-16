plugins {
    java
    application
}

// ⚠️ 이 모듈에는 Kotlin이 없다. 의도적이다.
// 001이 "Kotlin에서는 @Entity를 지울 수 없다"를 보였다면,
// 여기서는 그 대조군인 "Java에서는 지울 수 있다"를 실제 기동으로 확인한다.
//
// 그래서 001과 달리 hibernate-core와 H2를 넣는다.
// 바이트코드만 봐서는 "매핑이 실제로 됐는가"를 말할 수 없기 때문이다.

dependencies {
    implementation(libs.hibernate.core)
    runtimeOnly(libs.h2)
}

java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

application {
    mainClass.set("lab.jpa.xmlonly.Main")
}

tasks.named<JavaExec>("run") {
    // Hibernate 부팅 로그는 검증 결과를 가린다. 우리가 찍는 것만 남긴다.
    jvmArgs("-Dorg.jboss.logging.provider=jdk")
    systemProperty("java.util.logging.ConsoleHandler.level", "WARNING")
}
