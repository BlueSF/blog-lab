# 003 · `metadata-complete`는 빠진 선언을 채워주지 않는다

## 검증하는 주장

`metadata-complete="true"`는 어노테이션을 **무시**시키는 스위치다. 무시된 자리를 XML이 대신 채워주지는 않는다. 그래서 "어노테이션을 지우면 깨지는 매핑"을 `metadata-complete`로 우회하려 하면, 지웠을 때와 똑같이 깨진다.

이 주장은 반대 방향의 오해를 겨냥한다. `metadata-complete`를 켜면 XML이 이긴다는 설명을 보고 "그럼 어노테이션을 남겨둔 채 XML만 보게 하면 되겠다"고 읽기 쉽다. 실제로는 **XML이 이미 완전할 때만** 켤 수 있다.

세 시나리오를 같은 클래스로 돌린다. [`Order.java`](src/main/java/lab/jpa/metacomplete/Order.java)의 소스는 바뀌지 않고 `orm.xml`만 바뀐다.

| | `metadata-complete` | XML의 `<transient>` | 기대 |
| --- | --- | --- | --- |
| A | 없음 | 없음 | 기동 성공 — 클래스의 `@Transient`가 읽힌다 |
| B | `true` | 없음 | **기동 실패** — 어노테이션은 무시되고 XML엔 선언이 없다 |
| C | `true` | 있음 | 기동 성공 — XML이 완전하다 |

B가 요점이다. A와 B의 차이는 `metadata-complete` 속성 하나, B와 C의 차이는 `<transient name="cachedId"/>` 한 줄이다.

### 통제한 것

- **클래스는 하나이고 소스는 바뀌지 않는다.** 세 유닛이 같은 `Order`를 쓴다. 결과 차이를 전부 XML 탓으로 돌리기 위해서다.
- **`orders` 테이블에 `cachedId` 컬럼이 없다.** 이 필드가 영속 대상으로 잡히는 순간 `validate`가 실패하도록 만든 장치다. 스키마는 `Main`이 JDBC로 직접 만든다.
- **`hbm2ddl.auto`는 셋 다 `validate`다.** `none`이었다면 B도 조용히 기동한다. 그게 원본 글이 말하는 "개발에서는 재현되지 않는 형태"다.
- **`exclude-unlisted-classes`가 `true`다.** 클래스패스 스캔이 끼어들 여지를 없앤다.
- Java로 작성했다. `metadata-complete`는 JPA 명세의 동작이라 언어와 무관하고, Kotlin을 쓰면 컴파일러 플러그인이라는 변수가 섞인다.

## 실행

```bash
./verify.sh              # 검증 실행
./verify.sh --verbose    # Hibernate 부팅 로그까지 전부 출력
```

## 실제 출력

```
=== 세 XML의 차이 ===
  orm-a-annotations-win        metadata-complete: 없음   <transient>: 없음
  orm-b-complete-missing       metadata-complete: 있음   <transient>: 없음
  orm-c-complete-declared      metadata-complete: 있음   <transient>: 있음

=== 실행 ===
[기동 성공] metadata-complete 없음        + XML에 <transient> 없음
[기동 실패] metadata-complete="true"      + XML에 <transient> 없음
            Schema-validation: missing column [cachedId] in table [orders]
[기동 성공] metadata-complete="true"      + XML에 <transient> 있음
→ metadata-complete는 어노테이션을 무시시킬 뿐, 빠진 선언을 채워주지 않는다.
  B와 C의 차이는 XML의 <transient> 한 줄이다.
```

### 컬럼명에 관한 주의

B의 실패 메시지가 `cached_id`가 아니라 **`cachedId`**인 것에 주목할 것. 이 모듈은 순수 Hibernate라 기본 implicit naming 전략이 필드명을 그대로 쓴다. Spring Boot 환경에서는 `SpringPhysicalNamingStrategy`가 붙어 같은 상황에서 `cached_id`를 찾는다.

즉 컬럼명은 환경에 따라 다르고, **컬럼을 찾다가 실패한다는 사실은 같다.** 이 모듈이 검증하는 것은 후자다. `user_id`가 정상 매핑되는 이유는 XML에 `<column name="user_id"/>`로 명시했기 때문이지 네이밍 전략 덕이 아니다.

## 그래서

`metadata-complete`는 3관문(XSD엔 있으나 우리 XML이 안 쓴 것)을 **우회하는 수단이 아니다.** 그 관문을 이미 통과한 뒤에야 켤 수 있는 스위치다. 켜는 순간 "우리 XML에 빠진 선언이 하나도 없다"를 약속하는 셈이고, 약속이 거짓이면 B가 된다.

그리고 이건 [001](../001-jpa-entity-final)이 다룬 컴파일러 쪽 문제와는 완전히 별개다. `metadata-complete`는 런타임 스위치라, 켜든 끄든 Kotlin 컴파일러 플러그인은 여전히 `@Entity`를 본다.

## 원본 글

- [orm.xml로 옮길 수 있는 것과 없는 것](https://bluesocket.dev/posts/orm-xml-what-can-be-moved/) — "3관문 · XSD엔 있는데 우리 XML이 안 쓴 것" 절
