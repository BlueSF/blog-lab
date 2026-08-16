// Kotlin 버전을 여기서 한 번만 읽는다.
// gradle.properties의 kotlinVersion 값을 쓰고, -PkotlinVersion=2.2.20 으로 오버라이드 가능하다.
// pluginManagement 블록은 프로젝트 빌드 스크립트보다 먼저 평가되므로,
// 플러그인 버전 스위칭은 반드시 이 위치에서 해야 한다.
pluginManagement {
    val kotlinVersion = providers.gradleProperty("kotlinVersion").get()

    repositories {
        gradlePluginPortal()
        mavenCentral()
    }

    plugins {
        id("org.jetbrains.kotlin.jvm") version kotlinVersion
        id("org.jetbrains.kotlin.plugin.jpa") version kotlinVersion
    }
}

dependencyResolutionManagement {
    repositories {
        mavenCentral()
    }
}

rootProject.name = "blog-lab"

// 모듈은 NNN-slug 형식. 글이 발행될 때마다 한 줄씩 추가된다.
include("001-jpa-entity-final")
include("002-java-entity-xml-only")
include("003-metadata-complete")
