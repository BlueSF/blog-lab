import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("org.jetbrains.kotlin.jvm")
    id("org.jetbrains.kotlin.plugin.jpa")
}

// ⚠️ allOpen {} 블록을 넣지 마라.
// 이 모듈은 kotlin("plugin.jpa")가 단독으로 무엇을 하는지 측정하는 게 목적이다.
// allOpen을 명시하는 순간 "플러그인이 자동으로 해준 것"과 "내가 시킨 것"을 구분할 수 없다.
//
// 같은 이유로 spring-boot / hibernate-core 의존성도 넣지 않는다.
// 컴파일러 플러그인 단독 효과만 남긴다.

dependencies {
    // @Entity, @Id 애너테이션 하나만 필요하다. 런타임 JPA 구현체는 쓰지 않는다.
    compileOnly(libs.jakarta.persistence.api)
}

java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}
