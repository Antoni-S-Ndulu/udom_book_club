package ndulu.udom_book_club.servlets;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.Comparator;
import java.util.Locale;
import java.util.UUID;
import javax.sql.DataSource;

@WebServlet(name = "LiveRoomServlet", urlPatterns = {"/live-room"})
@MultipartConfig(
        fileSizeThreshold = 1024 * 64,
        maxFileSize = 1024 * 1024 * 15,
        maxRequestSize = 1024 * 1024 * 20
)
public class LiveRoomServlet extends HttpServlet {

    private static final String DEFAULT_JDBC_URL = "jdbc:postgresql://localhost:5432/udom_bookclub";
    private static final String DEFAULT_DB_USER = "club_user";
    private static final String DEFAULT_DB_PASSWORD = "your_password";
    private static final long MAX_MEDIA_BYTES = 1024L * 1024L * 15L;

    public record RoomState(
            long id,
            String title,
            Long bookId,
            String bookTitle,
            String status,
            boolean allowMemberMics,
            Timestamp startedAt
    ) {}

    public record ParticipantItem(
            long userId,
            String fullName,
            String regNo,
            String role,
            boolean canSpeak,
            boolean isMuted,
            boolean handRaised
    ) {}

    public record ChatMessageItem(
            long id,
            long userId,
            String senderName,
            String senderRole,
            String messageText,
            Integer pinnedPage,
            String replyToSender,
            String replyToText,
            String attachmentId,
            String attachmentName,
            String attachmentMime,
            Long attachmentSize,
            String attachmentKind,
            Timestamp createdAt
    ) {}

    private record StoredAttachment(
            String id,
            String originalName,
            String mimeType,
            long sizeBytes,
            String kind
    ) {}

    public static Path getTemporaryRoomDirectory(long roomId) {
        String baseTmp = System.getProperty("java.io.tmpdir");
        return Paths.get(baseTmp, "udom-bookclub-live", "room-" + roomId);
    }

    public static void purgeTemporaryRoomDirectory(long roomId) {
        Path roomDir = getTemporaryRoomDirectory(roomId).normalize();
        if (!Files.exists(roomDir)) {
            return;
        }
        try (var walk = Files.walk(roomDir)) {
            walk.sorted(Comparator.reverseOrder()).forEach(path -> {
                try {
                    Files.deleteIfExists(path);
                } catch (IOException ignored) {
                }
            });
        } catch (IOException ignored) {
        }
    }

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        Long userId = (session != null && session.getAttribute("userId") instanceof Long)
                ? (Long) session.getAttribute("userId")
                : null;

        if (userId == null) {
            resp.sendRedirect(req.getContextPath() + "/login?next=/live-room");
            return;
        }

        if (session.getAttribute("flashMessage") != null) {
            req.setAttribute("flashMessage", session.getAttribute("flashMessage"));
            session.removeAttribute("flashMessage");
        }

        try (Connection conn = openConnection()) {
            RoomState room = loadRoomState(conn);
            ParticipantItem[] participants = loadParticipants(conn, room.id());
            ChatMessageItem[] messages = loadMessages(conn, room.id());

            ParticipantItem currentParticipant = null;
            for (ParticipantItem p : participants) {
                if (p.userId() == userId) {
                    currentParticipant = p;
                    break;
                }
            }

            req.setAttribute("room", room);
            req.setAttribute("participants", participants);
            req.setAttribute("messages", messages);
            req.setAttribute("currentParticipant", currentParticipant);
            req.getRequestDispatcher("/WEB-INF/jsp/live-room.jsp").forward(req, resp);
        } catch (SQLException ex) {
            throw new ServletException("Error loading UDOM Book Club live room", ex);
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        Long userId = (session != null && session.getAttribute("userId") instanceof Long)
                ? (Long) session.getAttribute("userId")
                : null;

        if (userId == null) {
            resp.sendRedirect(req.getContextPath() + "/login?next=/live-room");
            return;
        }

        String role = (session.getAttribute("userRole") instanceof String)
                ? (String) session.getAttribute("userRole")
                : "MEMBER";
        boolean isAdmin = "ADMIN".equalsIgnoreCase(role);

        String action = trimOrNull(req.getParameter("action"));

        try (Connection conn = openConnection()) {
            RoomState room = loadRoomState(conn);
            long roomId = room.id();

            if (action == null) {
                resp.sendRedirect(req.getContextPath() + "/live-room");
                return;
            }

            switch (action) {
                case "startRoom" -> {
                    if (!isAdmin) {
                        session.setAttribute("flashMessage", "Only an admin can start the live room.");
                        break;
                    }
                    purgeTemporaryRoomDirectory(roomId);
                    String title = trimOrNull(req.getParameter("roomTitle"));
                    Long bookId = parseLongOrNull(req.getParameter("bookId"));
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE live_rooms SET status = 'LIVE', title = COALESCE(?, title), "
                            + "book_id = ?, started_by = ?, started_at = CURRENT_TIMESTAMP, "
                            + "updated_at = CURRENT_TIMESTAMP WHERE id = ?")) {
                        ps.setString(1, title);
                        if (bookId != null) {
                            ps.setLong(2, bookId);
                        } else {
                            ps.setNull(2, java.sql.Types.BIGINT);
                        }
                        ps.setLong(3, userId);
                        ps.setLong(4, roomId);
                        ps.executeUpdate();
                    }
                    upsertParticipant(conn, roomId, userId, true, false, false);
                    session.setAttribute("flashMessage", "Live room started. Members can now join.");
                }
                case "stopRoom" -> {
                    if (!isAdmin) {
                        session.setAttribute("flashMessage", "Only an admin can end the live session.");
                        break;
                    }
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
                    purgeTemporaryRoomDirectory(roomId);
                    session.setAttribute("flashMessage",
                            "Live session ended. Chat messages, temporary media, and participants have been cleared.");
                }
                case "toggleAllMics" -> {
                    if (!isAdmin) {
                        session.setAttribute("flashMessage", "Only an admin can change member speaking permissions.");
                        break;
                    }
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
                            nextAllow ? "Member microphones allowed by admin." : "Member microphones disabled by admin.");
                }
                case "setSpeakerPermission" -> {
                    if (!isAdmin) {
                        session.setAttribute("flashMessage", "Only an admin can manage individual speaker rights.");
                        break;
                    }
                    Long targetUserId = parseLongOrNull(req.getParameter("targetUserId"));
                    boolean allowSpeak = "true".equalsIgnoreCase(req.getParameter("canSpeak"));
                    if (targetUserId != null) {
                        try (PreparedStatement ps = conn.prepareStatement(
                                "UPDATE live_room_participants SET can_speak = ?, "
                                + "is_muted = CASE WHEN ? = FALSE THEN TRUE ELSE is_muted END, "
                                + "hand_raised = CASE WHEN ? = TRUE THEN FALSE ELSE hand_raised END "
                                + "WHERE room_id = ? AND user_id = ?")) {
                            ps.setBoolean(1, allowSpeak);
                            ps.setBoolean(2, allowSpeak);
                            ps.setBoolean(3, allowSpeak);
                            ps.setLong(4, roomId);
                            ps.setLong(5, targetUserId);
                            ps.executeUpdate();
                        }
                        session.setAttribute("flashMessage",
                                allowSpeak ? "Speaker permission granted." : "Speaker permission revoked and mic muted.");
                    }
                }
                case "joinRoom" -> {
                    if (!"LIVE".equalsIgnoreCase(room.status()) && !isAdmin) {
                        session.setAttribute("flashMessage", "The live room is not open yet. Wait for an admin to start.");
                        break;
                    }
                    boolean initialCanSpeak = isAdmin || room.allowMemberMics();
                    upsertParticipant(conn, roomId, userId, initialCanSpeak, true, false);
                    session.setAttribute("flashMessage", "Joined live room (microphone starts muted for low data/noise control).");
                }
                case "leaveRoom" -> {
                    try (PreparedStatement ps = conn.prepareStatement(
                            "DELETE FROM live_room_participants WHERE room_id = ? AND user_id = ?")) {
                        ps.setLong(1, roomId);
                        ps.setLong(2, userId);
                        ps.executeUpdate();
                    }
                    session.setAttribute("flashMessage", "Left the live room.");
                }
                case "toggleSelfMute" -> {
                    if (!"LIVE".equalsIgnoreCase(room.status()) && !isAdmin) {
                        session.setAttribute("flashMessage", "Room is currently closed.");
                        break;
                    }
                    ParticipantItem me = findParticipant(conn, roomId, userId);
                    if (me == null) {
                        upsertParticipant(conn, roomId, userId, isAdmin || room.allowMemberMics(), true, false);
                        me = findParticipant(conn, roomId, userId);
                    }
                    if (me != null) {
                        boolean currentlyMuted = me.isMuted();
                        if (currentlyMuted && !isAdmin && (!room.allowMemberMics() || !me.canSpeak())) {
                            session.setAttribute("flashMessage", "Your microphone is currently locked by the admin.");
                            break;
                        }
                        boolean nextMuted = !currentlyMuted;
                        try (PreparedStatement ps = conn.prepareStatement(
                                "UPDATE live_room_participants SET is_muted = ?, last_seen_at = CURRENT_TIMESTAMP "
                                + "WHERE room_id = ? AND user_id = ?")) {
                            ps.setBoolean(1, nextMuted);
                            ps.setLong(2, roomId);
                            ps.setLong(3, userId);
                            ps.executeUpdate();
                        }
                        session.setAttribute("flashMessage", nextMuted ? "Microphone turned OFF." : "Microphone turned ON.");
                    }
                }
                case "toggleRaiseHand" -> {
                    ParticipantItem me = findParticipant(conn, roomId, userId);
                    boolean nextHand = (me == null) ? true : !me.handRaised();
                    boolean keepMuted = (me == null) ? true : me.isMuted();
                    boolean keepCanSpeak = (me == null) ? (isAdmin || room.allowMemberMics()) : me.canSpeak();
                    upsertParticipant(conn, roomId, userId, keepCanSpeak, keepMuted, nextHand);
                    if ("fetch".equalsIgnoreCase(req.getHeader("X-Requested-With"))) {
                        resp.setStatus(HttpServletResponse.SC_NO_CONTENT);
                        return;
                    }
                    session.setAttribute("flashMessage", nextHand ? "Hand raised." : "Hand lowered.");
                }
                case "sendChat" -> {
                    String text = trimOrNull(req.getParameter("messageText"));
                    Integer pinnedPage = parseIntOrNull(req.getParameter("pinnedPage"));
                    String replyToSender = trimOrNull(req.getParameter("replyToSender"));
                    String replyToText = trimOrNull(req.getParameter("replyToText"));
                    if (replyToSender != null && replyToSender.length() > 120) {
                        replyToSender = replyToSender.substring(0, 120);
                    }
                    if (replyToText != null && replyToText.length() > 240) {
                        replyToText = replyToText.substring(0, 240);
                    }

                    StoredAttachment attachment = saveTemporaryAttachment(req, roomId);
                    if (text == null && attachment != null) {
                        text = "Shared file: " + attachment.originalName();
                    }

                    if (text != null || attachment != null) {
                        if (text != null && text.length() > 500) {
                            text = text.substring(0, 500);
                        }
                        long insertedId = insertChatMessage(
                                conn, roomId, userId, text, pinnedPage,
                                replyToSender, replyToText, attachment);

                        if ("fetch".equalsIgnoreCase(req.getHeader("X-Requested-With"))) {
                            String senderName = (session.getAttribute("userName") instanceof String s) ? s : "Member";
                            resp.setStatus(HttpServletResponse.SC_OK);
                            resp.setContentType("application/json;charset=UTF-8");
                            StringBuilder json = new StringBuilder("{");
                            json.append("\"id\":").append(insertedId);
                            json.append(",\"senderName\":\"").append(escapeJson(senderName)).append("\"");
                            json.append(",\"senderRole\":\"").append(escapeJson(role)).append("\"");
                            json.append(",\"text\":\"").append(escapeJson(text == null ? "" : text)).append("\"");
                            json.append(",\"pinnedPage\":").append((pinnedPage != null && pinnedPage > 0) ? pinnedPage : "null");
                            json.append(",\"replyToSender\":").append(replyToSender != null ? "\"" + escapeJson(replyToSender) + "\"" : "null");
                            json.append(",\"replyToText\":").append(replyToText != null ? "\"" + escapeJson(replyToText) + "\"" : "null");
                            if (attachment != null) {
                                json.append(",\"attachment\":{");
                                json.append("\"id\":\"").append(escapeJson(attachment.id())).append("\",");
                                json.append("\"name\":\"").append(escapeJson(attachment.originalName())).append("\",");
                                json.append("\"mime\":\"").append(escapeJson(attachment.mimeType())).append("\",");
                                json.append("\"size\":").append(attachment.sizeBytes()).append(",");
                                json.append("\"kind\":\"").append(escapeJson(attachment.kind())).append("\"");
                                json.append("}");
                            } else {
                                json.append(",\"attachment\":null");
                            }
                            json.append("}");
                            resp.getWriter().write(json.toString());
                            return;
                        }
                    }
                }
                default -> {
                    // Ignore unknown actions
                }
            }
        } catch (SQLException ex) {
            throw new ServletException("Error updating live room state", ex);
        }

        resp.sendRedirect(req.getContextPath() + "/live-room");
    }

    private StoredAttachment saveTemporaryAttachment(HttpServletRequest req, long roomId)
            throws ServletException, IOException {
        String contentType = req.getContentType();
        if (contentType == null || !contentType.toLowerCase(Locale.ROOT).startsWith("multipart/")) {
            return null;
        }
        Part filePart;
        try {
            filePart = req.getPart("mediaFile");
        } catch (Exception ex) {
            return null;
        }
        if (filePart == null || filePart.getSize() <= 0) {
            return null;
        }
        if (filePart.getSize() > MAX_MEDIA_BYTES) {
            throw new ServletException("Attachment exceeds maximum size of 15 MB.");
        }

        String rawSubmitted = filePart.getSubmittedFileName();
        String originalName = (rawSubmitted != null && !rawSubmitted.isBlank())
                ? Paths.get(rawSubmitted).getFileName().toString().replaceAll("[\\r\\n\"\\\\/]", "_")
                : "session-media";
        if (originalName.isBlank()) {
            originalName = "session-media";
        }

        String mime = filePart.getContentType();
        if (mime == null || mime.isBlank() || "application/octet-stream".equalsIgnoreCase(mime)) {
            mime = guessMimeFromExtension(originalName);
        }

        String kind = classifyKind(originalName, mime);
        String id = UUID.randomUUID().toString().replace("-", "");

        Path roomDir = getTemporaryRoomDirectory(roomId).normalize();
        Files.createDirectories(roomDir);
        Path targetFile = roomDir.resolve(id).normalize();

        try (InputStream in = filePart.getInputStream()) {
            Files.copy(in, targetFile, StandardCopyOption.REPLACE_EXISTING);
        }

        return new StoredAttachment(id, originalName, mime, filePart.getSize(), kind);
    }

    private String guessMimeFromExtension(String filename) {
        String lower = filename.toLowerCase(Locale.ROOT);
        if (lower.endsWith(".png")) return "image/png";
        if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return "image/jpeg";
        if (lower.endsWith(".gif")) return "image/gif";
        if (lower.endsWith(".webp")) return "image/webp";
        if (lower.endsWith(".pdf")) return "application/pdf";
        if (lower.endsWith(".mp3")) return "audio/mpeg";
        if (lower.endsWith(".ogg") || lower.endsWith(".opus")) return "audio/ogg";
        if (lower.endsWith(".wav")) return "audio/wav";
        if (lower.endsWith(".mp4")) return "video/mp4";
        if (lower.endsWith(".webm")) return "video/webm";
        if (lower.endsWith(".txt")) return "text/plain; charset=UTF-8";
        return "application/octet-stream";
    }

    private String classifyKind(String filename, String mime) {
        String lowerMime = mime.toLowerCase(Locale.ROOT);
        String lowerName = filename.toLowerCase(Locale.ROOT);
        if (lowerMime.startsWith("image/") || lowerName.matches(".*\\.(png|jpe?g|gif|webp)$")) {
            return "image";
        }
        if ("application/pdf".equals(lowerMime) || lowerName.endsWith(".pdf")) {
            return "pdf";
        }
        if (lowerMime.startsWith("audio/") || lowerName.matches(".*\\.(mp3|wav|ogg|m4a|opus)$")) {
            return "audio";
        }
        if (lowerMime.startsWith("video/") || lowerName.matches(".*\\.(mp4|webm|mov)$")) {
            return "video";
        }
        return "file";
    }

    private long insertChatMessage(Connection conn, long roomId, long userId, String text,
                                   Integer pinnedPage, String replyToSender, String replyToText,
                                   StoredAttachment attachment) throws SQLException {
        String sql =
                "INSERT INTO live_room_messages "
                + "(room_id, user_id, message_text, pinned_page, reply_to_sender, reply_to_text, "
                + " attachment_id, attachment_name, attachment_mime, attachment_size, attachment_kind) "
                + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) RETURNING id";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, roomId);
            ps.setLong(2, userId);
            ps.setString(3, text);
            if (pinnedPage != null && pinnedPage > 0) {
                ps.setInt(4, pinnedPage);
            } else {
                ps.setNull(4, java.sql.Types.INTEGER);
            }
            if (replyToSender != null) {
                ps.setString(5, replyToSender);
            } else {
                ps.setNull(5, java.sql.Types.VARCHAR);
            }
            if (replyToText != null) {
                ps.setString(6, replyToText);
            } else {
                ps.setNull(6, java.sql.Types.VARCHAR);
            }
            if (attachment != null) {
                ps.setString(7, attachment.id());
                ps.setString(8, attachment.originalName());
                ps.setString(9, attachment.mimeType());
                ps.setLong(10, attachment.sizeBytes());
                ps.setString(11, attachment.kind());
            } else {
                ps.setNull(7, java.sql.Types.VARCHAR);
                ps.setNull(8, java.sql.Types.VARCHAR);
                ps.setNull(9, java.sql.Types.VARCHAR);
                ps.setNull(10, java.sql.Types.BIGINT);
                ps.setNull(11, java.sql.Types.VARCHAR);
            }
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getLong("id") : 0L;
            }
        }
    }

    private RoomState loadRoomState(Connection conn) throws SQLException {
        String sql =
                "SELECT lr.id, lr.title, lr.book_id, b.title AS book_title, "
                + "       lr.status, lr.allow_member_mics, lr.started_at "
                + "FROM live_rooms lr "
                + "LEFT JOIN books b ON b.id = lr.book_id "
                + "ORDER BY lr.id ASC LIMIT 1";
        try (PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                return new RoomState(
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
        return new RoomState(1L, "UDOM Book Club Live Discussion", null, null, "CLOSED", true, null);
    }

    private ParticipantItem[] loadParticipants(Connection conn, long roomId) throws SQLException {
        ParticipantItem[] buf = new ParticipantItem[16];
        int count = 0;
        String sql =
                "SELECT p.user_id, u.full_name, u.reg_no, u.role, p.can_speak, p.is_muted, p.hand_raised "
                + "FROM live_room_participants p "
                + "JOIN users u ON u.id = p.user_id "
                + "WHERE p.room_id = ? "
                + "ORDER BY CASE WHEN UPPER(u.role) = 'ADMIN' THEN 0 ELSE 1 END, "
                + "         p.hand_raised DESC, p.joined_at ASC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, roomId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    if (count == buf.length) {
                        ParticipantItem[] next = new ParticipantItem[buf.length * 2];
                        System.arraycopy(buf, 0, next, 0, buf.length);
                        buf = next;
                    }
                    buf[count++] = new ParticipantItem(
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
        ParticipantItem[] result = new ParticipantItem[count];
        System.arraycopy(buf, 0, result, 0, count);
        return result;
    }

    private ParticipantItem findParticipant(Connection conn, long roomId, long userId) throws SQLException {
        String sql =
                "SELECT p.user_id, u.full_name, u.reg_no, u.role, p.can_speak, p.is_muted, p.hand_raised "
                + "FROM live_room_participants p "
                + "JOIN users u ON u.id = p.user_id "
                + "WHERE p.room_id = ? AND p.user_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, roomId);
            ps.setLong(2, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return new ParticipantItem(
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
        return null;
    }

    private void upsertParticipant(Connection conn, long roomId, long userId,
                                   boolean canSpeak, boolean isMuted, boolean handRaised) throws SQLException {
        String sql =
                "INSERT INTO live_room_participants (room_id, user_id, can_speak, is_muted, hand_raised, last_seen_at) "
                + "VALUES (?, ?, ?, ?, ?, CURRENT_TIMESTAMP) "
                + "ON CONFLICT (room_id, user_id) DO UPDATE SET "
                + "  can_speak = EXCLUDED.can_speak, "
                + "  hand_raised = EXCLUDED.hand_raised, "
                + "  last_seen_at = CURRENT_TIMESTAMP";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, roomId);
            ps.setLong(2, userId);
            ps.setBoolean(3, canSpeak);
            ps.setBoolean(4, isMuted);
            ps.setBoolean(5, handRaised);
            ps.executeUpdate();
        }
    }

    private ChatMessageItem[] loadMessages(Connection conn, long roomId) throws SQLException {
        ChatMessageItem[] buf = new ChatMessageItem[24];
        int count = 0;
        String sql =
                "SELECT m.id, m.user_id, u.full_name, u.role, m.message_text, m.pinned_page, "
                + "       m.reply_to_sender, m.reply_to_text, m.attachment_id, m.attachment_name, "
                + "       m.attachment_mime, m.attachment_size, m.attachment_kind, m.created_at "
                + "FROM live_room_messages m "
                + "JOIN users u ON u.id = m.user_id "
                + "WHERE m.room_id = ? "
                + "ORDER BY m.created_at DESC, m.id DESC LIMIT 30";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, roomId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    if (count == buf.length) {
                        ChatMessageItem[] next = new ChatMessageItem[buf.length * 2];
                        System.arraycopy(buf, 0, next, 0, buf.length);
                        buf = next;
                    }
                    buf[count++] = new ChatMessageItem(
                            rs.getLong("id"),
                            rs.getLong("user_id"),
                            rs.getString("full_name"),
                            rs.getString("role"),
                            rs.getString("message_text"),
                            rs.getObject("pinned_page", Integer.class),
                            rs.getString("reply_to_sender"),
                            rs.getString("reply_to_text"),
                            rs.getString("attachment_id"),
                            rs.getString("attachment_name"),
                            rs.getString("attachment_mime"),
                            rs.getObject("attachment_size", Long.class),
                            rs.getString("attachment_kind"),
                            rs.getTimestamp("created_at")
                    );
                }
            }
        }
        ChatMessageItem[] ordered = new ChatMessageItem[count];
        for (int i = 0; i < count; i++) {
            ordered[i] = buf[count - 1 - i];
        }
        return ordered;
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

    private Integer parseIntOrNull(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        try {
            return Integer.parseInt(value.trim());
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    private String escapeJson(String value) {
        if (value == null) {
            return "";
        }
        return value
                .replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\n", "\\n")
                .replace("\r", "\\r")
                .replace("\t", "\\t");
    }
}