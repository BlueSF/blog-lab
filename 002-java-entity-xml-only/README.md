# 002 · Java 엔티티는 어노테이션 0개로도 매핑된다

## 검증하는 주장

[001](../001-jpa-entity-final)은 Kotlin에서 `@Entity`를 지울 수 없다는 것을 바이트코드로 보였다. 이 모듈은 그 대조군이다. **Java에서는 클래스에서 어노테이션을 전부 지우고 `orm.xml`만으로 매핑해도 실제로 동작한다.**

001과 달리 여기서는 바이트코드를 보지 않는다. "매핑됐다"는 주장은 결국 INSERT가 나가고 다시 읽히는지로만 증명되기 때문이다. 그래서 이 모듈에는 `hibernate-core`와 H2가 들어간다.

관찰 대상인 [`Order.java`](src/main/java/lab/jpa/xmlonly/Order.java)에는 `jakarta.persistence` import도, 어노테이션도 없다. 이 클래스가 엔티티라는 사실은 오직 [`orm.xml`](src/main/resources/META-INF/orm.xml)에만 적혀 있다.

```java
public class Order {

    protected Order() {   // Hibernate가 리플렉션으로 호출한다. 어노테이션과 무관하다.
    }

    private Long id;
    private Long userId;
    ...
}
```

Kotlin에서 이 `protected Order() {}` 한 줄의 자리를 컴파일러 플러그인이 대신하고, 그 플러그인의 트리거가 `@Entity`라는 것이 001의 결론이었다. Java에는 그 연결고리가 없다. 생성자 확보가 JPA 어노테이션과 완전히 분리되어 있다.

### 통제한 것

- **`exclude-unlisted-classes`가 `true`다.** 이게 이 모듈의 핵심 장치다. 클래스패스 스캔을 꺼 버리므로 `Order`가 엔티티로 잡히는 경로는 `orm.xml` 하나뿐이다. 스캔이 켜져 있으면 "어노테이션 덕에 잡힌 것 아니냐"는 반론을 배제할 수 없다.
- **`metadata-complete`를 쓰지 않았다.** 무시할 어노테이션 자체가 없기 때문이다. Kotlin이라면 여기서 `@Entity`가 남아 이 속성을 논해야 한다.
- **런타임에 어노테이션 개수를 다시 센다.** `Order.class.getAnnotations().length != 0`이면 즉시 예외를 던진다. 소스를 고치다 전제가 조용히 깨지는 것을 막는다. `verify.sh`도 실행 전에 import 줄과 어노테이션 줄을 따로 검사한다.
- Hibernate는 6.6 세대로 고정했다. `orm.xml` / `persistence.xml`에 적은 스키마 버전(3.1)과 맞물려 있으므로, 버전을 올리면 두 XML의 `version` 속성도 같이 봐야 한다.

## 실행

```bash
./verify.sh              # 검증 실행
./verify.sh --verbose    # Hibernate 부팅 로그까지 전부 출력
```

JDK 17 이상만 있으면 된다. DB는 인메모리 H2라 따로 띄울 것이 없다.

## 실제 출력

```
=== 소스 확인 ===
  jakarta.persistence import: 없음
  어노테이션: 없음

=== 실행 ===
[1] Order 클래스의 어노테이션 개수: 0
[2] 메타모델에 Order가 엔티티로 등록됨: true
[3] persist 성공, 생성된 id: 1
[4] find 성공, user_id: 42

→ 어노테이션 0개인 Java 클래스가 orm.xml만으로 매핑됐다.
```

`[2]`는 XML만 보고 엔티티로 등록됐다는 뜻이고, `[3]`과 `[4]`는 그 등록이 이름뿐이 아니라 실제 SQL까지 이어진다는 뜻이다. 둘을 나눠 찍는 이유는, 메타모델에는 올라갔지만 컬럼 매핑이 어긋나 기동만 되는 경우를 구분하기 위해서다.

## 001과 나란히 놓으면

| | Java (이 모듈) | Kotlin (001) |
| --- | --- | --- |
| no-arg 생성자 | `protected Order() {}` 한 줄. 어노테이션과 무관 | 플러그인이 **어노테이션을 보고** 합성 |
| final / 프록시 | 기본 non-final | 기본 final. all-open이 **어노테이션 기준으로** 해제 |
| 클래스에서 어노테이션 제거 | **가능** (이 모듈이 증명) | 불가능. 어떤 형태로든 남는다 |

Java에서 어노테이션은 매핑 메타데이터일 뿐이라 전부 XML로 옮길 수 있다. Kotlin에서는 매핑 메타데이터인 동시에 컴파일러 스위치라서, XML이 컴파일러에게 말을 걸 수 없는 이상 무언가는 반드시 남는다.

## 원본 글

- [Kotlin에서 @Entity는 지울 수 없다](https://bluesocket.dev/posts/kotlin-entity-cannot-be-removed/) — "Java와 Kotlin은 결정적으로 다르다" 절
