package ndulu.udom_book_club.servlets;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Duration;
import java.time.Instant;
import java.util.HashSet;
import java.util.Set;
import javax.sql.DataSource;

@WebServlet(name = "DashboardServlet", urlPatterns = {"/dashboard", "/books"})
public class DashboardServlet extends HttpServlet {

    private static final String DEFAULT_JDBC_URL = "jdbc:postgresql://localhost:5432/udom_bookclub";
    private static final String DEFAULT_DB_USER = "club_user";
    private static final String DEFAULT_DB_PASSWORD = "your_password";
    private static final Duration REMINDER_INTERVAL = Duration.ofHours(12);

    public record CategoryItem(long id, String name, String description) {}

    public record ReadingProgressItem(
            long bookId,
            String title,
            String author,
            String coverPath,
            String fileFormat,
            String categoryName,
            int currentPage,
            Integer totalPages,
            BigDecimal progressPercent,
            Timestamp lastReadAt,
            boolean remindersEnabled,
            boolean reminderDue
    ) {}

    public record BookItem(
            long id,
            String title,
            String author,
            String synopsis,
            String coverPath,
            String fileFormat,
            Integer totalPages,
            boolean bookOfTheMonth,
            String categoryName,
            boolean isFavorite
    ) {}

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        Long userId = (session != null && session.getAttribute("userId") instanceof Long)
                ? (Long) session.getAttribute("userId")
                : null;

        String searchQuery = trimOrNull(req.getParameter("q"));
        Long selectedCategoryId = parseLongOrNull(req.getParameter("categoryId"));

        if (session != null && session.getAttribute("flashMessage") != null) {
            req.setAttribute("flashMessage", session.getAttribute("flashMessage"));
            session.removeAttribute("flashMessage");
        }

        CategoryItem[] categories = new CategoryItem[0];
        ReadingProgressItem[] currentlyReading = new ReadingProgressItem[0];
        ReadingProgressItem[] reminderDueBooks = new ReadingProgressItem[0];
        BookItem[] catalogBooks = new BookItem[0];
        BookItem[] favoriteBooks = new BookItem[0];
        Set<Long> favoriteBookIds = new HashSet<>();
        BookItem bookOfTheMonth = null;
        int completedCount = 0;

        try (Connection conn = openConnection()) {
            categories = loadCategories(conn);

            if (userId != null) {
                favoriteBookIds = loadFavoriteBookIds(conn, userId);
                favoriteBooks = loadFavoriteBooks(conn, userId);

                ReadingProgressItem[] activeBuffer = new ReadingProgressItem[16];
                ReadingProgressItem[] dueBuffer = new ReadingProgressItem[16];
                int activeCount = 0;
                int dueCount = 0;

                Instant now = Instant.now();
                String progressSql =
                        "SELECT rp.book_id, rp.current_page, rp.total_pages, rp.progress_percent, "
                        + "       rp.last_read_at, rp.last_reminded_at, rp.reminders_enabled, "
                        + "       b.title, b.author, b.cover_path, b.file_format, c.name AS category_name "
                        + "FROM reading_progress rp "
                        + "JOIN books b ON b.id = rp.book_id "
                        + "LEFT JOIN categories c ON c.id = b.category_id "
                        + "WHERE rp.user_id = ? "
                        + "ORDER BY rp.last_read_at DESC";

                try (PreparedStatement ps = conn.prepareStatement(progressSql)) {
                    ps.setLong(1, userId);
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            BigDecimal pct = rs.getBigDecimal("progress_percent");
                            double progressVal = (pct != null) ? pct.doubleValue() : 0.0;
                            Timestamp lastReadTs = rs.getTimestamp("last_read_at");
                            Timestamp lastRemindedTs = rs.getTimestamp("last_reminded_at");
                            boolean remindersEnabled = rs.getBoolean("reminders_enabled");

                            if (progressVal >= 100.0) {
                                completedCount++;
                                continue;
                            }

                            boolean dueForReminder = false;
                            if (remindersEnabled && lastReadTs != null) {
                                Duration sinceRead = Duration.between(lastReadTs.toInstant(), now);
                                boolean past12hRead = sinceRead.compareTo(REMINDER_INTERVAL) >= 0;
                                boolean past12hReminded = (lastRemindedTs == null)
                                        || Duration.between(lastRemindedTs.toInstant(), now).compareTo(REMINDER_INTERVAL) >= 0;
                                dueForReminder = past12hRead && past12hReminded;
                            }

                            Integer totalPagesObj = rs.getObject("total_pages", Integer.class);
                            BigDecimal roundedPct = (pct != null)
                                    ? pct.setScale(0, RoundingMode.HALF_UP)
                                    : BigDecimal.ZERO;

                            ReadingProgressItem item = new ReadingProgressItem(
                                    rs.getLong("book_id"),
                                    rs.getString("title"),
                                    rs.getString("author"),
                                    rs.getString("cover_path"),
                                    rs.getString("file_format"),
                                    rs.getString("category_name"),
                                    rs.getInt("current_page"),
                                    totalPagesObj,
                                    roundedPct,
                                    lastReadTs,
                                    remindersEnabled,
                                    dueForReminder
                            );

                            if (activeCount == activeBuffer.length) {
                                activeBuffer = growArray(activeBuffer);
                            }
                            activeBuffer[activeCount++] = item;

                            if (dueForReminder) {
                                if (dueCount == dueBuffer.length) {
                                    dueBuffer = growArray(dueBuffer);
                                }
                                dueBuffer[dueCount++] = item;
                            }
                        }
                    }
                }

                currentlyReading = trimReadingArray(activeBuffer, activeCount);
                reminderDueBooks = trimReadingArray(dueBuffer, dueCount);
            }

            StringBuilder booksSql = new StringBuilder(
                    "SELECT b.id, b.title, b.author, b.synopsis, b.cover_path, b.file_format, "
                    + "       b.total_pages, b.book_of_the_month, c.name AS category_name "
                    + "FROM books b "
                    + "LEFT JOIN categories c ON c.id = b.category_id "
                    + "WHERE 1=1 "
            );

            String likePattern = (searchQuery != null) ? ("%" + searchQuery.toLowerCase() + "%") : null;
            if (selectedCategoryId != null) {
                booksSql.append("AND b.category_id = ? ");
            }
            if (likePattern != null) {
                booksSql.append("AND (LOWER(b.title) LIKE ? OR LOWER(b.author) LIKE ? OR LOWER(COALESCE(c.name, '')) LIKE ?) ");
            }
            booksSql.append("ORDER BY b.book_of_the_month DESC, b.created_at DESC, b.title ASC");

            BookItem[] bookBuffer = new BookItem[16];
            int bookCount = 0;

            try (PreparedStatement ps = conn.prepareStatement(booksSql.toString())) {
                int paramIndex = 1;
                if (selectedCategoryId != null) {
                    ps.setLong(paramIndex++, selectedCategoryId);
                }
                if (likePattern != null) {
                    ps.setString(paramIndex++, likePattern);
                    ps.setString(paramIndex++, likePattern);
                    ps.setString(paramIndex++, likePattern);
                }

                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        long bookId = rs.getLong("id");
                        boolean isBotm = rs.getBoolean("book_of_the_month");
                        Integer totalPagesObj = rs.getObject("total_pages", Integer.class);

                        BookItem book = new BookItem(
                                bookId,
                                rs.getString("title"),
                                rs.getString("author"),
                                rs.getString("synopsis"),
                                rs.getString("cover_path"),
                                rs.getString("file_format"),
                                totalPagesObj,
                                isBotm,
                                rs.getString("category_name"),
                                favoriteBookIds.contains(bookId)
                        );

                        if (bookCount == bookBuffer.length) {
                            bookBuffer = growArray(bookBuffer);
                        }
                        bookBuffer[bookCount++] = book;

                        if (bookOfTheMonth == null && isBotm) {
                            bookOfTheMonth = book;
                        }
                    }
                }
            }

            catalogBooks = trimBookArray(bookBuffer, bookCount);
            if (bookOfTheMonth == null && catalogBooks.length > 0 && searchQuery == null && selectedCategoryId == null) {
                bookOfTheMonth = catalogBooks[0];
            }

        } catch (SQLException ex) {
            throw new ServletException("Error loading UDOM Book Club dashboard data", ex);
        }

        req.setAttribute("categories", categories);
        req.setAttribute("currentlyReading", currentlyReading);
        req.setAttribute("reminderDueBooks", reminderDueBooks);
        req.setAttribute("catalogBooks", catalogBooks);
        req.setAttribute("favoriteBooks", favoriteBooks);
        req.setAttribute("bookOfTheMonth", bookOfTheMonth);
        req.setAttribute("completedCount", completedCount);
        req.setAttribute("searchQuery", searchQuery);
        req.setAttribute("selectedCategoryId", selectedCategoryId);

        req.getRequestDispatcher("/WEB-INF/jsp/dashboard.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        Long userId = (session != null && session.getAttribute("userId") instanceof Long)
                ? (Long) session.getAttribute("userId")
                : null;

        if (userId == null) {
            resp.sendRedirect(req.getContextPath() + "/login");
            return;
        }

        String action = req.getParameter("action");
        Long bookId = parseLongOrNull(req.getParameter("bookId"));

        if ("toggleFavorite".equals(action) && bookId != null) {
            try (Connection conn = openConnection()) {
                boolean exists;
                try (PreparedStatement check = conn.prepareStatement(
                        "SELECT 1 FROM favorites WHERE user_id = ? AND book_id = ?")) {
                    check.setLong(1, userId);
                    check.setLong(2, bookId);
                    try (ResultSet rs = check.executeQuery()) {
                        exists = rs.next();
                    }
                }

                if (exists) {
                    try (PreparedStatement del = conn.prepareStatement(
                            "DELETE FROM favorites WHERE user_id = ? AND book_id = ?")) {
                        del.setLong(1, userId);
                        del.setLong(2, bookId);
                        del.executeUpdate();
                    }
                    session.setAttribute("flashMessage", "Removed book from your favorites.");
                } else {
                    try (PreparedStatement ins = conn.prepareStatement(
                            "INSERT INTO favorites (user_id, book_id) VALUES (?, ?) ON CONFLICT DO NOTHING")) {
                        ins.setLong(1, userId);
                        ins.setLong(2, bookId);
                        ins.executeUpdate();
                    }
                    session.setAttribute("flashMessage", "Added book to your favorites.");
                }
            } catch (SQLException ex) {
                throw new ServletException("Error updating favorite book", ex);
            }
        }

        resp.sendRedirect(req.getContextPath() + "/dashboard");
    }

    private CategoryItem[] loadCategories(Connection conn) throws SQLException {
        CategoryItem[] buffer = new CategoryItem[12];
        int count = 0;
        String sql = "SELECT id, name, description FROM categories ORDER BY name ASC";
        try (PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                if (count == buffer.length) {
                    buffer = growArray(buffer);
                }
                buffer[count++] = new CategoryItem(
                        rs.getLong("id"),
                        rs.getString("name"),
                        rs.getString("description")
                );
            }
        }
        CategoryItem[] result = new CategoryItem[count];
        System.arraycopy(buffer, 0, result, 0, count);
        return result;
    }

    private Set<Long> loadFavoriteBookIds(Connection conn, Long userId) throws SQLException {
        Set<Long> ids = new HashSet<>();
        String sql = "SELECT book_id FROM favorites WHERE user_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ids.add(rs.getLong("book_id"));
                }
            }
        }
        return ids;
    }

    private BookItem[] loadFavoriteBooks(Connection conn, Long userId) throws SQLException {
        BookItem[] buffer = new BookItem[12];
        int count = 0;
        String sql =
                "SELECT b.id, b.title, b.author, b.synopsis, b.cover_path, b.file_format, "
                + "       b.total_pages, b.book_of_the_month, c.name AS category_name "
                + "FROM favorites f "
                + "JOIN books b ON b.id = f.book_id "
                + "LEFT JOIN categories c ON c.id = b.category_id "
                + "WHERE f.user_id = ? "
                + "ORDER BY f.created_at DESC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    if (count == buffer.length) {
                        buffer = growArray(buffer);
                    }
                    buffer[count++] = new BookItem(
                            rs.getLong("id"),
                            rs.getString("title"),
                            rs.getString("author"),
                            rs.getString("synopsis"),
                            rs.getString("cover_path"),
                            rs.getString("file_format"),
                            rs.getObject("total_pages", Integer.class),
                            rs.getBoolean("book_of_the_month"),
                            rs.getString("category_name"),
                            true
                    );
                }
            }
        }
        return trimBookArray(buffer, count);
    }

    private CategoryItem[] growArray(CategoryItem[] source) {
        CategoryItem[] next = new CategoryItem[source.length * 2];
        System.arraycopy(source, 0, next, 0, source.length);
        return next;
    }

    private ReadingProgressItem[] growArray(ReadingProgressItem[] source) {
        ReadingProgressItem[] next = new ReadingProgressItem[source.length * 2];
        System.arraycopy(source, 0, next, 0, source.length);
        return next;
    }

    private BookItem[] growArray(BookItem[] source) {
        BookItem[] next = new BookItem[source.length * 2];
        System.arraycopy(source, 0, next, 0, source.length);
        return next;
    }

    private ReadingProgressItem[] trimReadingArray(ReadingProgressItem[] source, int count) {
        ReadingProgressItem[] result = new ReadingProgressItem[count];
        System.arraycopy(source, 0, result, 0, count);
        return result;
    }

    private BookItem[] trimBookArray(BookItem[] source, int count) {
        BookItem[] result = new BookItem[count];
        System.arraycopy(source, 0, result, 0, count);
        return result;
    }

    private Connection openConnection() throws SQLException {
        Object attr = getServletContext().getAttribute("dataSource");
        if (attr instanceof DataSource) {
            return ((DataSource) attr).getConnection();
        }
        try {
            Class.forName("org.postgresql.Driver");
        } catch (ClassNotFoundException e) {
            throw new SQLException("PostgreSQL JDBC Driver not found", e);
        }
        String url = envOrDefault("DB_URL", DEFAULT_JDBC_URL);
        String user = envOrDefault("DB_USER", DEFAULT_DB_USER);
        String pass = envOrDefault("DB_PASSWORD", DEFAULT_DB_PASSWORD);
        return DriverManager.getConnection(url, user, pass);
    }

    private String envOrDefault(String key, String fallback) {
        String val = System.getenv(key);
        return (val != null && !val.isBlank()) ? val.trim() : fallback;
    }

    private String trimOrNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }

    private Long parseLongOrNull(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        try {
            return Long.parseLong(value.trim());
        } catch (NumberFormatException ex) {
            return null;
        }
    }
}