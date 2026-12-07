package ndulu.udom_book_club.servlets;

import at.favre.lib.crypto.bcrypt.BCrypt;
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
import javax.sql.DataSource;

@WebServlet(name = "LoginServlet", urlPatterns = {"/login"})
public class LoginServlet extends HttpServlet {

    private static final String DEFAULT_JDBC_URL = "jdbc:postgresql://localhost:5432/udom_bookclub";
    private static final String DEFAULT_DB_USER = "club_user";
    private static final String DEFAULT_DB_PASSWORD = "your_password";

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession existingSession = req.getSession(false);
        if (existingSession != null && existingSession.getAttribute("userId") != null) {
            resp.sendRedirect(req.getContextPath() + "/dashboard");
            return;
        }

        if (existingSession != null && existingSession.getAttribute("flashMessage") != null) {
            req.setAttribute("flashMessage", existingSession.getAttribute("flashMessage"));
            existingSession.removeAttribute("flashMessage");
        }

        String nextUrl = sanitizeNextUrl(req.getParameter("next"));
        if (nextUrl != null) {
            req.setAttribute("nextUrl", nextUrl);
        }

        req.getRequestDispatcher("/WEB-INF/jsp/login.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");

        String loginIdRaw = trimOrNull(req.getParameter("loginId"));
        String password = req.getParameter("password");
        String nextUrl = sanitizeNextUrl(req.getParameter("next"));

        req.setAttribute("formLoginId", loginIdRaw);
        if (nextUrl != null) {
            req.setAttribute("nextUrl", nextUrl);
        }

        if (loginIdRaw == null || password == null || password.isEmpty()) {
            req.setAttribute("errorMessage", "Please enter your email or registration number and password.");
            req.getRequestDispatcher("/WEB-INF/jsp/login.jsp").forward(req, resp);
            return;
        }

        String normalizedEmail = loginIdRaw.toLowerCase();
        String normalizedRegNo = loginIdRaw.toUpperCase();

        String sql =
                "SELECT id, full_name, reg_no, email, password_hash, role "
                + "FROM users "
                + "WHERE LOWER(email) = ? OR UPPER(reg_no) = ? "
                + "LIMIT 1";

        try (Connection conn = openConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, normalizedEmail);
            stmt.setString(2, normalizedRegNo);

            try (ResultSet rs = stmt.executeQuery()) {
                if (!rs.next()) {
                    req.setAttribute("errorMessage", "Invalid email/registration number or password.");
                    req.getRequestDispatcher("/WEB-INF/jsp/login.jsp").forward(req, resp);
                    return;
                }

                String storedHash = rs.getString("password_hash");
                BCrypt.Result verifyResult = BCrypt.verifyer()
                        .verify(password.toCharArray(), storedHash);

                if (!verifyResult.verified) {
                    req.setAttribute("errorMessage", "Invalid email/registration number or password.");
                    req.getRequestDispatcher("/WEB-INF/jsp/login.jsp").forward(req, resp);
                    return;
                }

                long userId = rs.getLong("id");
                String fullName = rs.getString("full_name");
                String dbRegNo = rs.getString("reg_no");
                String dbEmail = rs.getString("email");
                String role = rs.getString("role");

                // Prevent session fixation by rotating the session on sign-in
                HttpSession oldSession = req.getSession(false);
                if (oldSession != null) {
                    oldSession.invalidate();
                }

                HttpSession session = req.getSession(true);
                session.setAttribute("userId", userId);
                session.setAttribute("userName", fullName);
                session.setAttribute("userRegNo", dbRegNo);
                session.setAttribute("userEmail", dbEmail);
                session.setAttribute("userRole", role);
                session.setAttribute("flashMessage", "Welcome back, " + fullName + "!");

                String redirectTarget = (nextUrl != null)
                        ? req.getContextPath() + nextUrl
                        : req.getContextPath() + "/dashboard";
                resp.sendRedirect(redirectTarget);
            }
        } catch (SQLException ex) {
            throw new ServletException("Error authenticating member", ex);
        }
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

    private String sanitizeNextUrl(String next) {
        if (next == null || next.isBlank()) {
            return null;
        }
        String trimmed = next.trim();
        // Allow only relative application paths starting with a single '/'
        if (trimmed.startsWith("/") && !trimmed.startsWith("//")) {
            return trimmed;
        }
        return null;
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
}