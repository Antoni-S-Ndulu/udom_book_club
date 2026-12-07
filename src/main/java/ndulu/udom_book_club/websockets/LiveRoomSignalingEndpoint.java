package ndulu.udom_book_club.websockets;

import jakarta.servlet.http.HttpSession;
import jakarta.websocket.CloseReason;
import jakarta.websocket.EndpointConfig;
import jakarta.websocket.OnClose;
import jakarta.websocket.OnError;
import jakarta.websocket.OnMessage;
import jakarta.websocket.OnOpen;
import jakarta.websocket.Session;
import jakarta.websocket.server.HandshakeRequest;
import jakarta.websocket.server.ServerEndpoint;
import jakarta.websocket.server.ServerEndpointConfig;
import java.io.IOException;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

@ServerEndpoint(
        value = "/ws/live-room",
        configurator = LiveRoomSignalingEndpoint.SessionConfigurator.class
)
public class LiveRoomSignalingEndpoint {

    private static final Map<String, PeerConnectionInfo> PEERS = new ConcurrentHashMap<>();

    private record PeerConnectionInfo(
            Session wsSession,
            long userId,
            String userName,
            String role
    ) {}

    public static class SessionConfigurator extends ServerEndpointConfig.Configurator {
        @Override
        public void modifyHandshake(ServerEndpointConfig sec,
                                    HandshakeRequest request,
                                    jakarta.websocket.HandshakeResponse response) {
            Object httpSessObj = request.getHttpSession();
            if (httpSessObj instanceof HttpSession httpSession) {
                sec.getUserProperties().put("httpSession", httpSession);
            }
        }
    }

    @OnOpen
    public void onOpen(Session session, EndpointConfig config) throws IOException {
        HttpSession httpSession = (HttpSession) config.getUserProperties().get("httpSession");
        if (httpSession == null || !(httpSession.getAttribute("userId") instanceof Long userId)) {
            session.close(new CloseReason(CloseReason.CloseCodes.VIOLATED_POLICY, "Authentication required"));
            return;
        }

        String userName = httpSession.getAttribute("userName") instanceof String s ? s : "Member";
        String role = httpSession.getAttribute("userRole") instanceof String r ? r : "MEMBER";

        PeerConnectionInfo self = new PeerConnectionInfo(session, userId, userName, role);
        PEERS.put(session.getId(), self);

        String joinedPayload = "{\"type\":\"peer-joined\",\"peerId\":\"" + escapeJson(session.getId())
                + "\",\"userId\":" + userId
                + ",\"userName\":\"" + escapeJson(userName)
                + "\",\"role\":\"" + escapeJson(role) + "\"}";
        broadcastExcept(session.getId(), joinedPayload);

        StringBuilder peersJson = new StringBuilder("[");
        boolean first = true;
        for (Map.Entry<String, PeerConnectionInfo> entry : PEERS.entrySet()) {
            if (entry.getKey().equals(session.getId())) {
                continue;
            }
            if (!first) {
                peersJson.append(',');
            }
            first = false;
            PeerConnectionInfo p = entry.getValue();
            peersJson.append("{\"peerId\":\"").append(escapeJson(entry.getKey()))
                    .append("\",\"userId\":").append(p.userId())
                    .append(",\"userName\":\"").append(escapeJson(p.userName()))
                    .append("\",\"role\":\"").append(escapeJson(p.role())).append("\"}");
        }
        peersJson.append("]");

        String welcomePayload = "{\"type\":\"room-peers\",\"selfPeerId\":\"" + escapeJson(session.getId())
                + "\",\"peers\":" + peersJson + "}";
        sendSafe(session, welcomePayload);
    }

    @OnMessage
    public void onMessage(String rawMessage, Session sender) {
        PeerConnectionInfo senderInfo = PEERS.get(sender.getId());
        if (senderInfo == null || rawMessage == null || rawMessage.isBlank() || rawMessage.length() > 131072) {
            return;
        }

        String type = extractJsonString(rawMessage, "type");
        if (type == null) {
            return;
        }

        String targetPeerId = extractJsonString(rawMessage, "targetPeerId");

        switch (type) {
            case "offer", "answer", "ice" -> {
                if (targetPeerId != null) {
                    PeerConnectionInfo target = PEERS.get(targetPeerId);
                    if (target != null && target.wsSession().isOpen()) {
                        String forwarded = injectSenderMeta(
                                rawMessage, sender.getId(), senderInfo.userName(), senderInfo.role());
                        sendSafe(target.wsSession(), forwarded);
                    }
                }
            }
            case "mute-state", "speaking", "sync-state", "chat-message", "session-ended", "hand-state" -> {
                String forwarded = injectSenderMeta(
                        rawMessage, sender.getId(), senderInfo.userName(), senderInfo.role());
                broadcastExcept(sender.getId(), forwarded);
            }
            default -> {
                // Ignore unknown signaling message types
            }
        }
    }

    @OnClose
    public void onClose(Session session, CloseReason reason) {
        PeerConnectionInfo removed = PEERS.remove(session.getId());
        if (removed != null) {
            String leftPayload = "{\"type\":\"peer-left\",\"peerId\":\"" + escapeJson(session.getId())
                    + "\",\"userId\":" + removed.userId() + "}";
            broadcastExcept(session.getId(), leftPayload);
        }
    }

    @OnError
    public void onError(Session session, Throwable throwable) {
        if (session != null) {
            PEERS.remove(session.getId());
        }
    }

    private void broadcastExcept(String excludePeerId, String jsonPayload) {
        for (Map.Entry<String, PeerConnectionInfo> entry : PEERS.entrySet()) {
            if (!entry.getKey().equals(excludePeerId) && entry.getValue().wsSession().isOpen()) {
                sendSafe(entry.getValue().wsSession(), jsonPayload);
            }
        }
    }

    private void sendSafe(Session target, String payload) {
        try {
            synchronized (target) {
                if (target.isOpen()) {
                    target.getBasicRemote().sendText(payload);
                }
            }
        } catch (IOException ignored) {
            // Connection closed concurrently
        }
    }

    private String injectSenderMeta(String json, String senderPeerId, String senderName, String senderRole) {
        String trimmed = json.trim();
        if (!trimmed.startsWith("{") || !trimmed.endsWith("}")) {
            return json;
        }
        String addition = "\"senderPeerId\":\"" + escapeJson(senderPeerId)
                + "\",\"senderName\":\"" + escapeJson(senderName)
                + "\",\"senderRole\":\"" + escapeJson(senderRole) + "\",";
        return "{" + addition + trimmed.substring(1);
    }

    private String extractJsonString(String json, String key) {
        String pattern = "\"" + key + "\"";
        int keyIdx = json.indexOf(pattern);
        if (keyIdx < 0) {
            return null;
        }
        int colonIdx = json.indexOf(':', keyIdx + pattern.length());
        if (colonIdx < 0) {
            return null;
        }
        int firstQuote = json.indexOf('"', colonIdx + 1);
        if (firstQuote < 0) {
            return null;
        }
        StringBuilder sb = new StringBuilder();
        boolean escaped = false;
        for (int i = firstQuote + 1; i < json.length(); i++) {
            char c = json.charAt(i);
            if (escaped) {
                switch (c) {
                    case 'n' -> sb.append('\n');
                    case 'r' -> sb.append('\r');
                    case 't' -> sb.append('\t');
                    default -> sb.append(c);
                }
                escaped = false;
            } else if (c == '\\') {
                escaped = true;
            } else if (c == '"') {
                return sb.toString();
            } else {
                sb.append(c);
            }
        }
        return null;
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