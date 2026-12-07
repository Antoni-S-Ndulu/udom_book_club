
package ndulu.udom_book_club.servlets;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import javax.sql.DataSource;

@WebServlet(name = "AdminDashboardServlet", urlPatterns = {"/admin/dashboard", "/admin/books"})
public class AdminDashboardServlet extends HttpServlet {

    private static final String DEFAULT_JDBC_URL = "jdbc:postgresql://localhost:5432/udom_bookclub";
    private static final String DEFAULT_DB_USER = "club_user";
    private static final String DEFAULT_DB_PASSWORD = "your_password";

    public record RoomControlState(
            long id,
            String title,
            Long bookId,
            String bookTitle,
            String status,
            boolean allowMemberMics,
            Timestamp startedAt
    ) {}

    public record BookOption(long id, String title, String author, boolean bookOfTheMonth) {}

    public record RoomMember(
            long userId,
            String fullName,
            String regNo,
            String role,
            boolean canSpeak,
            boolean isMuted,
            boolean handRaised
    ) {}

    public record AdminSummary(
            int totalMembers,
            int totalBooks,
            int activeParticipants,
            int raisedHands
    ) {}

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        if (!isAuthorizedAdmin(req, resp)) {
            return;
        }

        HttpSession session = req.getSession(false);
        if (session != null && session.getAttribute("flashMessage") != null) {
            req.setAttribute("flashMessage", session.getAttribute("flashMessage"));
            session.removeAttribute("flashMessage");
        }

        try (Connection conn = openConnection()) {
            RoomControlState room = loadRoomState(conn);
            BookOption[] books = loadBooks(conn);
            RoomMember[] participants = loadParticipants(conn, room.id());
            AdminSummary summary = loadSummary(conn, room.id(), participants);

            req.setAttribute("room", room);
            req.setAttribute("books", books);
            req.setAttribute("participants", participants);
            req.setAttribute("summary", summary);

            req.getRequestDispatcher("/WEB-INF/jsp/admin-dashboard.jsp").forward(req, resp);
        } catch (SQLException ex) {
            throw new ServletException("Error loading UDOM Book Club admin dashboard", ex);
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        if (!isAuthorizedAdmin(req, resp)) {
            return;
        }

        HttpSession session = req.getSession(false);
        Long adminUserId = (Long) session.getAttribute("userId");
        String action = trimOrNull(req.getParameter("action"));

        try (Connection conn = openConnection()) {
            RoomControlState room = loadRoomState(conn);
            long roomId = room.id();

            if ("startDiscussion".equals(action)) {
                String title = trimOrNull(req.getParameter("roomTitle"));
                Long bookId = parseLongOrNull(req.getParameter("bookId"));
                boolean allowMics = "on".equalsIgnoreCase(req.getParameter("allowMemberMics"))
                        || "true".equalsIgnoreCase(req.getParameter("allowMemberMics"));

                String sql = "UPDATE live_rooms SET status = 'LIVE', "
                        + "title = COALESCE(?, title), "
                        + "book_id = ?, "
                        + "allow_member_mics = ?, "
                        + "started_by = ?, "
                        + "started_at = CURRENT_TIMESTAMP, "
                        + "updated_at = CURRENT_TIMESTAMP "
                        + "WHERE id = ?";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, title);
                    if (bookId != null) {
                        ps.setLong(2, bookId);
                    } else {
                        ps.setNull(2, java.sql.Types.BIGINT);
                    }
                    ps.setBoolean(3, allowMics);
                    ps.setLong(4, adminUserId);
                    ps.setLong(5, roomId);
                    ps.executeUpdate();
                }

                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO live_room_participants (room_id, user_id, can_speak, is_muted, hand_raised, last_seen_at) "
                        + "VALUES (?, ?, TRUE, FALSE, FALSE, CURRENT_TIMESTAMP) "
                        + "ON CONFLICT (room_id, user_id) DO UPDATE SET can_speak = TRUE, last_seen_at = CURRENT_TIMESTAMP")) {
                    ps.setLong(1, roomId);
                    ps.setLong(2, adminUserId);
                    ps.executeUpdate();
                }

                session.setAttribute("flashMessage", "Live discussion is now OPEN for members.");
            } else if ("stopDiscussion".equals(action)) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE live_rooms SET status = 'CLOSED', updated_at = CURRENT_TIMESTAMP WHERE id = ?")) {
                    ps.setLong(1, roomId);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "DELETE FROM live_room_messages WHERE room_id = ?")) {
                    ps.setLong(1, roomId);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "DELETE FROM live_room_participants WHERE room_id = ?")) {
                    ps.setLong(1, roomId);
                    ps.executeUpdate();
                }
                session.setAttribute("flashMessage",
                        "Live discussion closed. Chat messages and participants have been reset for the next session.");
            } else if ("toggleMemberMics".equals(action)) {
                boolean nextAllow = !room.allowMemberMics();
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE live_rooms SET allow_member_mics = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?")) {
                    ps.setBoolean(1, nextAllow);
                    ps.setLong(2, roomId);
                    ps.executeUpdate();
                }
                if (!nextAllow) {
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE live_room_participants p SET is_muted = TRUE "
                            + "FROM users u WHERE p.user_id = u.id AND p.room_id = ? AND UPPER(u.role) <> 'ADMIN'")) {
                        ps.setLong(1, roomId);
                        ps.executeUpdate();
                    }
                }
                session.setAttribute("flashMessage",
                        nextAllow ? "Member speaking & mic toggle allowed." : "Member microphones disabled.");
            } else if ("setMemberSpeak".equals(action)) {
                Long targetUserId = parseLongOrNull(req.getParameter("targetUserId"));
                boolean canSpeak = "true".equalsIgnoreCase(req.getParameter("canSpeak"));
                if (targetUserId != null) {
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE live_room_participants SET can_speak = ?, "
                            + "is_muted = CASE WHEN ? = FALSE THEN TRUE ELSE is_muted END, "
                            + "hand_raised = CASE WHEN ? = TRUE THEN FALSE ELSE hand_raised END "
                            + "WHERE room_id = ? AND user_id = ?")) {
                        ps.setBoolean(1, canSpeak);
                        ps.setBoolean(2, canSpeak);
                        ps.setBoolean(3, canSpeak);
                        ps.setLong(4, roomId);
                        ps.setLong(5, targetUserId);
                        ps.executeUpdate();
                    }
                    session.setAttribute("flashMessage",
                            canSpeak ? "Member allowed to speak live." : "Member speaking revoked & muted.");
                }
            }
        } catch (SQLException ex) {
            throw new ServletException("Error updating live discussion settings", ex);
        }

        resp.sendRedirect(req.getContextPath() + "/admin/dashboard");
    }

    private boolean isAuthorizedAdmin(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        HttpSession session = req.getSession(false);
        Long userId = (session != null && session.getAttribute("userId") instanceof Long)
                ? (Long) session.getAttribute("userId")
                : null;
        if (userId == null) {
            resp.sendRedirect(req.getContextPath() + "/login?next=/admin/dashboard");
            return false;
        }
        String role = (session.getAttribute("userRole") instanceof String)
                ? (String) session.getAttribute("userRole")
                : "MEMBER";
        if (!"ADMIN".equalsIgnoreCase(role)) {
            session.setAttribute("flashMessage", "Admin access is required to manage live discussions.");
            resp.sendRedirect(req.getContextPath() + "/dashboard");
            return false;
        }
        return true;
    }

    private RoomControlState loadRoomState(Connection conn) throws SQLException {
        String sql = "SELECT lr.id, lr.title, lr.book_id, b.title AS book_title, "
                + "       lr.status, lr.allow_member_mics, lr.started_at "
                + "FROM live_rooms lr "
                + "LEFT JOIN books b ON b.id = lr.book_id "
                + "ORDER BY lr.id ASC LIMIT 1";
        try (PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                return new RoomControlState(
                        rs.getLong("id"),
                        rs.getString("title"),
                        rs.getObject("book_id", Long.class),
                        rs.getString("book_title"),
                        rs.getString("status"),
                        rs.getBoolean("allow_member_mics"),
                        rs.getTimestamp("started_at")
                );
            }
        }
        return new RoomControlState(1L, "UDOM Book Club Live Discussion", null, null, "CLOSED", true, null);
    }

    private BookOption[] loadBooks(Connection conn) throws SQLException {
        BookOption[] buf = new BookOption[16];
        int count = 0;
        String sql = "SELECT id, title, author, book_of_the_month FROM books ORDER BY book_of_the_month DESC, title ASC";
        try (PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                if (count == buf.length) {
                    BookOption[] next = new BookOption[buf.length * 2];
                    System.arraycopy(buf, 0, next, 0, buf.length);
                    buf = next;
                }
                buf[count++] = new BookOption(
                        rs.getLong("id"),
                        rs.getString("title"),
                        rs.getString("author"),
                        rs.getBoolean("book_of_the_month")
                );
            }
        }
        BookOption[] result = new BookOption[count];
        System.arraycopy(buf, 0, result, 0, count);
        return result;
    }

    private RoomMember[] loadParticipants(Connection conn, long roomId) throws SQLException {
        RoomMember[] buf = new RoomMember[16];
        int count = 0;
        String sql = "SELECT p.user_id, u.full_name, u.reg_no, u.role, p.can_speak, p.is_muted, p.hand_raised "
                + "FROM live_room_participants p "
                + "JOIN users u ON u.id = p.user_id "
                + "WHERE p.room_id = ? "
                + "ORDER BY p.hand_raised DESC, CASE WHEN UPPER(u.role) = 'ADMIN' THEN 0 ELSE 1 END, u.full_name ASC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, roomId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    if (count == buf.length) {
                        RoomMember[] next = new RoomMember[buf.length * 2];
                        System.arraycopy(buf, 0, next, 0, buf.length);
                        buf = next;
                    }
                    buf[count++] = new RoomMember(
                            rs.getLong("user_id"),
                            rs.getString("full_name"),
                            rs.getString("reg_no"),
                            rs.getString("role"),
                            rs.getBoolean("can_speak"),
                            rs.getBoolean("is_muted"),
                            rs.getBoolean("hand_raised")
                    );
                }
            }
        }
        RoomMember[] result = new RoomMember[count];
        System.arraycopy(buf, 0, result, 0, count);
        return result;
    }

    private AdminSummary loadSummary(Connection conn, long roomId, RoomMember[] participants) throws SQLException {
        int totalMembers = 0;
        int totalBooks = 0;
        try (PreparedStatement ps = conn.prepareStatement("SELECT COUNT(*) FROM users");
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                totalMembers = rs.getInt(1);
            }
        }
        try (PreparedStatement ps = conn.prepareStatement("SELECT COUNT(*) FROM books");
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                totalBooks = rs.getInt(1);
            }
        }
        int raisedHands = 0;
        for (RoomMember m : participants) {
            if (m.handRaised()) {
                raisedHands++;
            }
        }
        return new AdminSummary(totalMembers, totalBooks, participants.length, raisedHands);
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
