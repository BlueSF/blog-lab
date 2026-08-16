package lab.jpa.metacomplete;

import jakarta.persistence.EntityManagerFactory;
import jakarta.persistence.Persistence;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.Statement;

/**
 * metadata-complete="true"가 무엇을 무시시키는지 세 시나리오로 확인한다.
 *
 * 클래스 소스는 하나이고 바뀌지 않는다. 바뀌는 것은 orm.xml뿐이다.
 * 그래야 결과 차이를 전부 XML 탓으로 돌릴 수 있다.
 */
public final class Main {

    /** orders 테이블에는 cached_id 컬럼이 없다. 이게 이 검증의 전부다. */
    private static final String SCHEMA = """
            CREATE TABLE orders (
                id      BIGINT PRIMARY KEY,
                user_id BIGINT NOT NULL
            )
            """;

    private record Scenario(String unit, String jdbcUrl, String label, boolean expectBoot) {
    }

    private static final Scenario[] SCENARIOS = {
            new Scenario("a-annotations-win", "jdbc:h2:mem:mc_a;DB_CLOSE_DELAY=-1",
                    "metadata-complete 없음        + XML에 <transient> 없음", true),
            new Scenario("b-complete-missing", "jdbc:h2:mem:mc_b;DB_CLOSE_DELAY=-1",
                    "metadata-complete=\"true\"      + XML에 <transient> 없음", false),
            new Scenario("c-complete-declared", "jdbc:h2:mem:mc_c;DB_CLOSE_DELAY=-1",
                    "metadata-complete=\"true\"      + XML에 <transient> 있음", true),
    };

    public static void main(String[] args) {
        boolean allAsExpected = true;

        for (Scenario s : SCENARIOS) {
            createSchema(s.jdbcUrl());

            boolean booted;
            String detail;
            try {
                EntityManagerFactory emf = Persistence.createEntityManagerFactory(s.unit());
                emf.close();
                booted = true;
                detail = "";
            } catch (Exception e) {
                booted = false;
                detail = rootMessage(e);
            }

            boolean asExpected = booted == s.expectBoot();
            allAsExpected &= asExpected;

            System.out.printf("[%s] %s%n", booted ? "기동 성공" : "기동 실패", s.label());
            if (!detail.isEmpty()) {
                System.out.printf("            %s%n", detail);
            }
            if (!asExpected) {
                System.out.printf("            ⚠ 기대값과 다르다 (기대: %s)%n",
                        s.expectBoot() ? "기동 성공" : "기동 실패");
            }
        }

        System.out.println();
        if (allAsExpected) {
            System.out.println("→ metadata-complete는 어노테이션을 무시시킬 뿐, 빠진 선언을 채워주지 않는다.");
            System.out.println("  B와 C의 차이는 XML의 <transient> 한 줄이다.");
        } else {
            System.out.println("→ 기대와 다른 결과가 있다. 위 ⚠ 표시를 확인해라.");
            throw new IllegalStateException("검증 실패");
        }
    }

    private static void createSchema(String jdbcUrl) {
        try (Connection conn = DriverManager.getConnection(jdbcUrl, "sa", "");
             Statement st = conn.createStatement()) {
            st.execute("DROP TABLE IF EXISTS orders");
            st.execute(SCHEMA);
        } catch (Exception e) {
            throw new IllegalStateException("스키마 생성 실패: " + jdbcUrl, e);
        }
    }

    /** 원인 사슬의 맨 끝 메시지가 실제 이유를 담고 있다. */
    private static String rootMessage(Throwable t) {
        Throwable cur = t;
        while (cur.getCause() != null) {
            cur = cur.getCause();
        }
        String msg = cur.getMessage();
        return msg == null ? cur.getClass().getSimpleName() : msg.trim();
    }
}
