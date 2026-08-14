# blog-lab

기술 블로그 글에서 주장한 동작을 독자가 직접 재현할 수 있게 만든 최소 예제 모음이다. 글 한 편당 모듈 하나가 대응하고, 각 모듈은 `verify.sh` 하나를 실행하면 글이 주장한 결과가 그대로 나온다. 이 레포의 목적은 코드를 보여주는 게 아니라 **주장을 검증 가능하게 만드는 것**이므로, 의존성은 검증에 필요한 최소한만 두고 각 모듈은 다른 모듈에 의존하지 않는다.

## 목차

| 번호 | 주제 | 글 | 모듈 | 핵심 주장 |
| ---- | ---- | -- | ---- | --------- |
| 001 | Kotlin JPA 엔티티의 `final` | (발행 예정) | [`001-jpa-entity-final`](./001-jpa-entity-final) | `@Entity`는 no-arg 생성자를 합성하지만, `final` 해제는 Kotlin 2.3.20부터다 |

## 실행

각 모듈 디렉터리에서 `verify.sh`를 실행한다.

```bash
cd 001-jpa-entity-final
./verify.sh
```

JDK 17 이상만 있으면 된다. Gradle은 wrapper가 받아온다.

전체 모듈 목록은 아래로도 볼 수 있다.

```bash
./gradlew modules
```

## 구조

```
blog-lab/
├── README.md                 # 이 파일. 전체 목차
├── settings.gradle.kts       # 모듈 등록 + Kotlin 버전 스위칭 지점
├── build.gradle.kts          # 공통 설정만
├── gradle.properties         # kotlinVersion (SSOT)
├── gradle/libs.versions.toml # 라이브러리 버전 카탈로그
└── NNN-slug/                 # 글 1편 = 모듈 1개
    ├── README.md             # 검증하는 주장 / 실행법 / 실제 출력
    ├── build.gradle.kts
    ├── verify.sh             # 이걸 실행하면 결론이 나온다
    └── src/
```

모듈 이름은 `NNN-slug` 형식이다. `NNN`은 발행 순서, `slug`는 글 URL과 맞춘다.

## 새 모듈 추가

1. `NNN-slug/` 디렉터리를 만든다.
2. `settings.gradle.kts`의 `include(...)`에 한 줄 추가한다.
3. 모듈 `README.md`에 **검증하려는 주장을 먼저 한 문단으로** 쓴다.
4. `verify.sh`를 쓰고, 실제 실행 출력을 모듈 README에 붙인다.
5. 위 목차 표에 행을 하나 추가한다. 모듈 링크는 상대경로(`./NNN-slug`)로 쓴다.

## 원칙

- **각 모듈은 독립 실행 가능하다.** 다른 모듈에 의존하지 않는다.
- **의존성은 검증에 필요한 최소한만.** 변수가 늘면 무엇이 원인인지 말할 수 없게 된다.
- **코드보다 README가 중요하다.** 뭘 왜 검증하는지가 명확해야 한다.
- **실행 결과를 재현할 수 있는 게 이 레포의 전부다.** 재현이 안 되면 그 모듈은 실패한 것이다.

## Kotlin 버전 스위칭

버전에 따라 동작이 달라지는 것을 보여주는 모듈이 있으므로, Kotlin 버전은 한 곳에서 갈아끼울 수 있게 해뒀다.

```bash
./gradlew build                          # gradle.properties의 kotlinVersion
./gradlew build -PkotlinVersion=2.2.20   # 오버라이드
```

값은 `settings.gradle.kts`의 `pluginManagement`가 읽는다. 플러그인 해석보다 먼저 평가돼야 하므로 버전 카탈로그가 아니라 `gradle.properties`에 둔다.
