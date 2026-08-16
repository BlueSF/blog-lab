# 001 · `@Entity`는 컴파일 시점에 클래스를 두 번 고친다

## 검증하는 주장

Kotlin에서 `@Entity`를 붙인 클래스는 소스에 아무것도 더 쓰지 않아도 컴파일 결과가 달라진다. 첫째, 파라미터가 없는 생성자가 합성된다(`kotlin-noarg`). 둘째, 클래스의 `ACC_FINAL` 플래그가 사라진다(`kotlin-allopen`). 그런데 이 둘은 도입 시점이 다르다. no-arg 합성은 예전부터 `kotlin("plugin.jpa")`가 해줬지만, **`final` 해제는 Kotlin 2.3.20에서야** `kotlin("plugin.jpa")`가 all-open의 jpa 프리셋을 자동 등록하면서 따라왔다. 그 전까지는 `allOpen { annotation("jakarta.persistence.Entity") }`를 직접 써야 했고, 안 쓰면 엔티티가 `final`인 채로 남았다. 이 모듈은 소스를 한 글자도 바꾸지 않고 Kotlin 버전만 갈아끼우며 `javap`로 그 경계를 직접 찍어 보여준다.

관찰 대상은 [`Demo.kt`](src/main/kotlin/lab/jpa/Demo.kt)의 두 클래스다. 프로퍼티, 타입, 기본값, 생성자 파라미터 순서까지 전부 같고 **차이는 `@Entity` 유무 하나뿐이다.** 그래야 바이트코드 차이를 전부 컴파일러 플러그인 탓으로 돌릴 수 있다.

```kotlin
@Entity
class Order(
    @Id val id: Long? = null,
    val userId: Long,
)

class OrderSummary(
    val id: Long? = null,
    val userId: Long,
)
```

### 통제한 것

- **의존성은 `jakarta.persistence-api` 하나뿐이다.** Spring도 Hibernate도 없다. 둘 중 하나라도 들어가면 "플러그인이 한 일"과 "프레임워크가 한 일"을 분리할 수 없다.
- **`allOpen {}` 블록이 없다.** 이게 이 모듈의 전부다. 명시적으로 등록해버리면 플러그인이 자동으로 해줬는지 검증할 방법이 사라진다. [`build.gradle.kts`](build.gradle.kts)를 열어 확인해라.
- Kotlin 버전은 `gradle.properties`의 `kotlinVersion` 한 곳에서만 온다. 나머지 빌드 설정은 버전 간에 동일하다.

## 실행

```bash
# 기본 버전(gradle.properties의 kotlinVersion)으로 1회 검증
./verify.sh

# 특정 버전으로 1회 검증
./verify.sh --kotlin 2.2.20

# 두 버전 연속 실행 후 비교표 (기본: 2.2.20 → gradle.properties 버전)
./verify.sh --compare

# 비교 대상 하한을 바꾸기
./verify.sh --compare --old 2.3.10
```

JDK 17 이상과 `javap`(JDK에 포함)만 있으면 된다. Gradle은 wrapper가 받아온다.

스크립트가 하는 일은 단순하다. `--rerun-tasks`로 강제 재컴파일한 뒤 `javap -p`로 클래스 선언과 생성자 목록을, `javap -v`의 첫 `flags:` 줄로 클래스 레벨 접근 플래그를 읽는다.

## 실제 출력

`./verify.sh --compare` 실행 결과 (Kotlin 2.2.20 vs 2.3.21, JDK 22, Gradle 9.7.0):

```
  컴파일 중 (Kotlin 2.2.20) ... done

=== Kotlin 2.2.20 ===

[Order       ]  public final class lab.jpa.Order          ← ACC_FINAL 있음
[OrderSummary]  public final class lab.jpa.OrderSummary   ← ACC_FINAL 있음

[Order       ]  no-arg 생성자: 있음
[OrderSummary]  no-arg 생성자: 없음

  javap -v 원문:
    Order        : flags: (0x0031) ACC_PUBLIC, ACC_FINAL, ACC_SUPER
    OrderSummary : flags: (0x0031) ACC_PUBLIC, ACC_FINAL, ACC_SUPER
  컴파일 중 (Kotlin 2.3.21) ... done

=== Kotlin 2.3.21 ===

[Order       ]  public class lab.jpa.Order                ← ACC_FINAL 없음
[OrderSummary]  public final class lab.jpa.OrderSummary   ← ACC_FINAL 있음

[Order       ]  no-arg 생성자: 있음
[OrderSummary]  no-arg 생성자: 없음

  javap -v 원문:
    Order        : flags: (0x0021) ACC_PUBLIC, ACC_SUPER
    OrderSummary : flags: (0x0031) ACC_PUBLIC, ACC_FINAL, ACC_SUPER

=== 비교: 2.2.20 vs 2.3.21 ===

                                    Kotlin 2.2.20  Kotlin 2.3.21
----------------------------------  -------------- --------------
Order (@Entity) : ACC_FINAL         있음           없음
Order (@Entity) : no-arg ctor       있음           있음
OrderSummary    : ACC_FINAL         있음           있음
OrderSummary    : no-arg ctor       없음           없음

→ 2.2.20 에서는 @Entity가 final을 풀지 못했고, 2.3.21 에서는 풀렸다.
  no-arg 생성자는 두 버전 모두 합성된다. 즉 이번에 바뀐 건 all-open 쪽뿐이다.
```

`javap -p Order.class` 원문을 그대로 보면 차이가 더 분명하다. `final` 하나만 사라진 게 아니라 **getter의 `final`까지 같이 풀린다.**

```java
// Kotlin 2.2.20
public final class lab.jpa.Order {
  public lab.jpa.Order(java.lang.Long, long);
  public final java.lang.Long getId();     // ← final
  public final long getUserId();           // ← final
  public lab.jpa.Order();                  // ← noarg가 합성
}

// Kotlin 2.3.21
public class lab.jpa.Order {               // ← final 없음
  public lab.jpa.Order(java.lang.Long, long);
  public java.lang.Long getId();           // ← final 없음
  public long getUserId();                 // ← final 없음
  public lab.jpa.Order();                  // ← noarg가 합성
}
```

Hibernate의 런타임 프록시는 엔티티를 상속해서 만든다. 그래서 `final`이 풀리는지 여부가 지연 로딩 동작과 직결된다.

## 버전별 차이

아래 표는 전부 이 모듈에서 실측한 값이다 (`./verify.sh --kotlin <버전>`).

| Kotlin  | no-arg 생성자 합성 | `ACC_FINAL` 해제 | 비고 |
| ------- | ------------------ | ---------------- | ---- |
| 2.2.20  | O                  | X                | `allOpen {}` 직접 선언 필요 |
| 2.3.0   | O                  | X                | 〃 |
| 2.3.10  | O                  | X                | 〃 |
| 2.3.20  | O                  | **O**            | **경계.** jpa 프리셋 자동 등록 |
| 2.3.21  | O                  | O                | 이 모듈의 기본값 |

경계는 마이너가 아니라 **2.3.10 → 2.3.20 사이**다. "2.3부터 된다"가 아니라 "2.3.20부터 된다"이므로, 2.3.0/2.3.10을 쓰고 있다면 여전히 `allOpen {}`이 필요하다.

`OrderSummary`는 모든 버전에서 `final`이고 no-arg 생성자가 없다. 대조군이 전 구간 불변이라는 게 위 결과가 `@Entity` 때문이라는 근거다.

## 관련 이슈

- [KT-79389](https://youtrack.jetbrains.com/issue/KT-79389) — *Add allopen plugin + JPA preset to kotlin.plugin.jpa* (resolved). 이 모듈이 관찰하는 변경 그 자체.
- [KT-28594](https://youtrack.jetbrains.com/issue/KT-28594) — *Add a 'jpa' pre-defined flavor to the allOpen compiler plugin.* (resolved). 2018년에 열려서 위 변경으로 닫힌 원류 이슈.

## 원본 글

- [Kotlin에서 @Entity는 지울 수 없다](https://bluesocket.dev/posts/kotlin-entity-cannot-be-removed/)
