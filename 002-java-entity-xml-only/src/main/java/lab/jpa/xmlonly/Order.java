package lab.jpa.xmlonly;

/**
 * 어노테이션이 하나도 없는 순수 Java 클래스다. import 문에 jakarta.persistence가 없는 것이 핵심이다.
 *
 * 이 클래스가 엔티티라는 사실은 오직 META-INF/orm.xml에만 적혀 있다.
 * 001의 Kotlin Order와 필드 구성을 맞춰 두었다. 비교 대상이기 때문이다.
 */
public class Order {

    // Hibernate가 리플렉션으로 호출한다. Java는 이 한 줄이면 되고, 어노테이션과 무관하다.
    // Kotlin에서 이 자리를 컴파일러 플러그인이 대신하는 것이 001의 주제였다.
    protected Order() {
    }

    private Long id;
    private Long userId;

    public Order(Long userId) {
        this.userId = userId;
    }

    public Long getId() {
        return id;
    }

    public Long getUserId() {
        return userId;
    }
}
