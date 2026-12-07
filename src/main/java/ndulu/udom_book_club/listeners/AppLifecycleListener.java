package ndulu.udom_book_club.listeners;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import jakarta.servlet.ServletContext;
import jakarta.servlet.ServletContextEvent;
import jakarta.servlet.ServletContextListener;
import jakarta.servlet.annotation.WebListener;

@WebListener
public class AppLifecycleListener implements ServletContextListener {

    private HikariDataSource dataSource;

    @Override
    public void contextInitialized(ServletContextEvent sce) {
        ServletContext ctx = sce.getServletContext();

        String jdbcUrl = firstNonBlank(
                System.getenv("DB_URL"),
                ctx.getInitParameter("DB_URL"),
                "jdbc:postgresql://localhost:5432/udom_bookclub"
        );
        String dbUser = firstNonBlank(
                System.getenv("DB_USER"),
                ctx.getInitParameter("DB_USER"),
                "club_user"
        );
        String dbPassword = firstNonBlank(
                System.getenv("DB_PASSWORD"),
                ctx.getInitParameter("DB_PASSWORD"),
                "your_password"
        );

        HikariConfig config = new HikariConfig();
        config.setDriverClassName("org.postgresql.Driver");
        config.setJdbcUrl(jdbcUrl);
        config.setUsername(dbUser);
        config.setPassword(dbPassword);

        config.setPoolName("UdomBookClubPool");
        config.setMaximumPoolSize(10);
        config.setMinimumIdle(2);
        config.setConnectionTimeout(10_000);
        config.setIdleTimeout(300_000);
        config.setMaxLifetime(1_200_000);

        // PostgreSQL performance & safety properties
        config.addDataSourceProperty("cachePrepStmts", "true");
        config.addDataSourceProperty("prepStmtCacheSize", "250");
        config.addDataSourceProperty("prepStmtCacheSqlLimit", "2048");
        config.addDataSourceProperty("ApplicationName", "UDOM-BookClub");

        this.dataSource = new HikariDataSource(config);
        ctx.setAttribute("dataSource", this.dataSource);
    }

    @Override
    public void contextDestroyed(ServletContextEvent sce) {
        if (this.dataSource != null && !this.dataSource.isClosed()) {
            this.dataSource.close();
        }
        sce.getServletContext().removeAttribute("dataSource");
    }

    private String firstNonBlank(String a, String b, String fallback) {
        if (a != null && !a.isBlank()) {
            return a.trim();
        }
        if (b != null && !b.isBlank()) {
            return b.trim();
        }
        return fallback;
    }
}