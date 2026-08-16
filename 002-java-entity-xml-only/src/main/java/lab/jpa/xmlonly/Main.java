package lab.jpa.xmlonly;

import jakarta.persistence.EntityManager;
import jakarta.persistence.EntityManagerFactory;
import jakarta.persistence.Persistence;

/**
 * 어노테이션 없는 Java 클래스가 orm.xml만으로 실제 영속화되는지 확인한다.
 *
 * 바이트코드 관찰(001)로는 여기까지 말할 수 없다. 매핑이 됐다는 것은 결국
 * INSERT가 나가고 다시 읽히는지로만 증명된다.
 */
public final class Main {

    public static void main(String[] args) {
        // (1) Order 클래스에 어노테이션이 정말 하나도 없는지부터 확인한다.
        //     이게 깨지면 나머지 검증은 의미가 없다.
        int annotationCount = Order.class.getAnnotations().length;
        if (annotationCount != 0) {
            throw new IllegalStateException(
                    "Order에 어노테이션이 " + annotationCount + "개 있다. 이 검증의 전제가 깨졌다.");
        }
        System.out.println("[1] Order 클래스의 어노테이션 개수: " + annotationCount);

        EntityManagerFactory emf = Persistence.createEntityManagerFactory("xml-only");
        try {
            // (2) XML만 보고 엔티티로 등록됐는가
            boolean managed = emf.getMetamodel().getEntities().stream()
                    .anyMatch(e -> e.getJavaType() == Order.class);
            System.out.println("[2] 메타모델에 Order가 엔티티로 등록됨: " + managed);

            // (3) 실제로 INSERT가 나가고 다시 읽히는가
            Long id = persistOrder(emf, 42L);
            System.out.println("[3] persist 성공, 생성된 id: " + id);

            Long userId = findUserId(emf, id);
            System.out.println("[4] find 성공, user_id: " + userId);

            boolean ok = managed && id != null && Long.valueOf(42L).equals(userId);
            System.out.println();
            System.out.println(ok
                    ? "→ 어노테이션 0개인 Java 클래스가 orm.xml만으로 매핑됐다."
                    : "→ 검증 실패. 위 항목을 확인해라.");
            if (!ok) {
                throw new IllegalStateException("검증 실패");
            }
        } finally {
            emf.close();
        }
    }

    private static Long persistOrder(EntityManagerFactory emf, long userId) {
        try (EntityManager em = emf.createEntityManager()) {
            em.getTransaction().begin();
            Order order = new Order(userId);
            em.persist(order);
            em.getTransaction().commit();
            return order.getId();
        }
    }

    private static Long findUserId(EntityManagerFactory emf, Long id) {
        try (EntityManager em = emf.createEntityManager()) {
            Order found = em.find(Order.class, id);
            return found == null ? null : found.getUserId();
        }
    }
}
