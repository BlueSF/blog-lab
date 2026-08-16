plugins {
    java
    application
}

// metadata-complete는 JPA 명세의 동작이라 언어와 무관하다.
// 002의 구성을 그대로 쓰는 이유도 그것이다 — Kotlin을 끌어들이면 컴파일러 플러그인 변수가 섞인다.

dependencies {
    implementation(libs.hibernate.core)
    runtimeOnly(libs.h2)
}

java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

application {
    mainClass.set("lab.jpa.metacomplete.Main")
}

tasks.named<JavaExec>("run") {
    jvmArgs("-Dorg.jboss.logging.provider=jdk")
}
