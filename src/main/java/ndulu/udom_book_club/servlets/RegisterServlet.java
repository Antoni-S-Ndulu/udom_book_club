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
import javax.naming.InitialContext;
import javax.naming.NamingException;
import javax.sql.DataSource;

@WebServlet(name = "RegisterServlet", urlPatterns = {"/register"})
public class RegisterServlet extends HttpServlet {

    private static final String DEFAULT_JDBC_URL = "jdbc:postgresql://localhost:5432/udom_bookclub";
    private static final String DEFAULT_DB_USER = "udom_admin";
    private static final String DEFAULT_DB_PASSWORD = "1744";

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");

        String fullName = trimOrNull(req.getParameter("fullName"));
        String regNoRaw = trimOrNull(req.getParameter("regNo"));
        String email = trimOrNull(req.getParameter("email"));
        String password = req.getParameter("password");
        String confirmPassword = req.getParameter("confirmPassword");

        String normalizedRegNo = (regNoRaw == null) ? null : regNoRaw.toUpperCase();
        String normalizedEmail = (email == null) ? null : email.toLowerCase();

        req.setAttribute("formFullName", fullName);
        req.setAttribute("formRegNo", normalizedRegNo);
        req.setAttribute("formEmail", email);

        if (fullName == null || normalizedEmail == null || password == null || confirmPassword == null) {
            req.setAttribute("errorMessage", "Please fill in all required fields.");
            req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
            return;
        }

        if (normalizedRegNo != null && !normalizedRegNo.matches("^[A-Z0-9/-]{3,60}$")) {
            req.setAttribute("errorMessage", "Registration number may only contain letters, numbers, hyphens, or slashes.");
            req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
            return;
        }

        if (!normalizedEmail.matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")) {
            req.setAttribute("errorMessage", "Please enter a valid email address.");
            req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
            return;
        }

        if (password.length() < 8) {
            req.setAttribute("errorMessage", "Password must be at least 8 characters long.");
            req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
            return;
        }

        if (!password.equals(confirmPassword)) {
            req.setAttribute("errorMessage", "Passwords do not match.");
            req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
            return;
        }

        String passwordHash = BCrypt.withDefaults().hashToString(12, password.toCharArray());

        String checkSql =
                "SELECT LOWER(email) AS email_match, UPPER(reg_no) AS reg_match "
                + "FROM users WHERE LOWER(email) = ? OR (? IS NOT NULL AND UPPER(reg_no) = ?)";
        String insertSql =
                "INSERT INTO users (full_name, reg_no, email, password_hash, role) "
                + "VALUES (?, ?, ?, ?, 'NORMAL_USER') RETURNING id, role";

        try (Connection conn = openConnection()) {
            try (PreparedStatement checkStmt = conn.prepareStatement(checkSql)) {
                checkStmt.setString(1, normalizedEmail);
                checkStmt.setString(2, normalizedRegNo);
                checkStmt.setString(3, normalizedRegNo);
                try (ResultSet rs = checkStmt.executeQuery()) {
                    while (rs.next()) {
                        if (normalizedEmail.equals(rs.getString("email_match"))) {
                            req.setAttribute("errorMessage", "An account with that email already exists.");
                            req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
                            return;
                        }
                        if (normalizedRegNo != null && normalizedRegNo.equals(rs.getString("reg_match"))) {
                            req.setAttribute("errorMessage", "An account with that Registration Number already exists.");
                            req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
                            return;
                        }
                    }
                }
            }

            long userId;
            String role;
            try (PreparedStatement insertStmt = conn.prepareStatement(insertSql)) {
                insertStmt.setString(1, fullName);
                insertStmt.setString(2, normalizedRegNo);
                insertStmt.setString(3, normalizedEmail);
                insertStmt.setString(4, passwordHash);
                try (ResultSet rs = insertStmt.executeQuery()) {
                    rs.next();
                    userId = rs.getLong("id");
                    role = rs.getString("role");
                }
            }

            HttpSession session = req.getSession(true);
            session.setAttribute("userId", userId);
            session.setAttribute("userName", fullName);
            session.setAttribute("userRegNo", normalizedRegNo);
            session.setAttribute("userEmail", normalizedEmail);
            session.setAttribute("userRole", role);
            session.setAttribute("flashMessage", "Welcome to UDOM Book Club, " + fullName + "!");

            resp.sendRedirect(req.getContextPath() + "/dashboard");
        } catch (SQLException ex) {
            if ("23505".equals(ex.getSQLState())) {
                String msg = ex.getMessage() != null && ex.getMessage().toLowerCase().contains("reg_no")
                        ? "An account with that Registration Number already exists."
                        : "An account with that email already exists.";
                req.setAttribute("errorMessage", msg);
                req.getRequestDispatcher("/WEB-INF/jsp/register.jsp").forward(req, resp);
                return;
            }
            throw new ServletException("Error registering new user", ex);
        }
    }

    private Connection openConnection() throws SQLException {
        Object attr = getServletContext().getAttribute("dataSource");
        if (attr instanceof DataSource) {
            return ((DataSource) attr).getConnection();
        }

        try {
            InitialContext ctx = new InitialContext();
            Object jndiDs = ctx.lookup("java:comp/env/jdbc/udomBookClub");
            if (jndiDs instanceof DataSource) {
                return ((DataSource) jndiDs).getConnection();
            }
        } catch (NamingException ignored) {
            // Fall through to direct JDBC connection if JNDI resource isn't configured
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
}