package lab.jpa

import jakarta.persistence.Entity
import jakarta.persistence.Id

/**
 * 두 클래스는 구조가 완전히 동일하다. 차이는 오직 @Entity 유무 하나뿐이다.
 * 그래야 바이트코드 차이를 전부 컴파일러 플러그인 탓으로 돌릴 수 있다.
 *
 * 프로퍼티 이름·타입·기본값·생성자 파라미터 순서까지 맞춰둔 것은 실수가 아니라 통제변인이다.
 * 여기를 수정할 때는 반드시 양쪽을 같이 수정해야 한다.
 */

@Entity
class Order(
    @Id val id: Long? = null,
    val userId: Long,
)

class OrderSummary(
    val id: Long? = null,
    val userId: Long,
)
