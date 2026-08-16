package lab.jpa.metacomplete;

import jakarta.persistence.Transient;

/**
 * 세 시나리오가 공유하는 단 하나의 클래스다. 소스는 바뀌지 않고 XML만 바뀐다.
 * 그래야 결과 차이를 전부 metadata-complete 탓으로 돌릴 수 있다.
 *
 * 핵심은 cachedId다. DB의 orders 테이블에는 cached_id 컬럼이 없으므로,
 * 이 필드가 영속 대상으로 잡히는 순간 validate가 실패한다.
 */
public class Order {

    protected Order() {
    }

    private Long id;
    private Long userId;

    // 이 어노테이션이 읽히면 제외되고, 무시되면 영속 대상이 된다.
    @Transient
    private Long cachedId;

    public Long getId() {
        return id;
    }

    public Long getUserId() {
        return userId;
    }

    public Long getCachedId() {
        return cachedId;
    }
}
