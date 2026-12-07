<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Admin Dashboard — UDOM Book Club</title>
    <link rel="icon" href="${pageContext.request.contextPath}/img/logo.jpeg" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/landing.css" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/dashboard.css" />
</head>
<body class="page-body">

    <header class="navbar">
        <div class="container nav-inner">
            <a href="${pageContext.request.contextPath}/" class="brand-box">
                <img src="${pageContext.request.contextPath}/img/logo.jpeg"
                     alt="UDOM Book Club Logo"
                     class="nav-logo" />
                <div class="brand-titles">
                    <span class="brand-name">UDOM Book Club</span>
                    <span class="brand-sub">Admin Control &bull; Discussion Manager</span>
                </div>
            </a>

            <nav class="nav-links" aria-label="Admin Navigation">
                <a href="${pageContext.request.contextPath}/dashboard">Member Hub</a>
                <a href="${pageContext.request.contextPath}/live-room" class="btn btn-gold btn-sm">Open Live Room</a>
                <a href="${pageContext.request.contextPath}/logout" class="btn btn-outline-navy btn-sm">Logout</a>
            </nav>
        </div>
    </header>

    <main class="container dash-main">
        <c:if test="${not empty flashMessage}">
            <div class="alert-banner" role="status">
                <span><c:out value="${flashMessage}" /></span>
            </div>
        </c:if>

        <!-- Admin Header & Club Metrics -->
        <section class="dash-top">
            <div class="welcome-card">
                <span class="eyebrow">UDOM Book Club Administration</span>
                <h1>Discussion &amp; Club Control Center</h1>
                <p class="dash-meta">
                    Admin: <strong><c:out value="${sessionScope.userName}" /></strong> &bull;
                    Room Status: <strong><c:out value="${room.status}" /></strong> &bull;
                    Member Mics: <strong><c:out value="${room.allowMemberMics ? 'Allowed' : 'Restricted'}" /></strong>
                </p>
            </div>

            <div class="stats-grid">
                <div class="stat-box">
                    <span class="stat-num"><c:out value="${summary.activeParticipants}" /></span>
                    <span class="stat-label">In Live Room</span>
                </div>
                <div class="stat-box">
                    <span class="stat-num"><c:out value="${summary.raisedHands}" /></span>
                    <span class="stat-label">Hands Raised</span>
                </div>
                <div class="stat-box">
                    <span class="stat-num"><c:out value="${summary.totalMembers}" /></span>
                    <span class="stat-label">Club Members</span>
                </div>
                <div class="stat-box">
                    <span class="stat-num"><c:out value="${summary.totalBooks}" /></span>
                    <span class="stat-label">Catalog Books</span>
                </div>
            </div>
        </section>

        <section class="dash-layout-two-col">
            <!-- Left: Start / Allow Discussion & Room Settings -->
            <div class="catalog-column">
                <div class="info-card spotlight-sidebar">
                    <span class="badge-gold">Live Discussion Controls</span>
                    <h2 style="margin: 0.45rem 0 0.25rem; color: var(--navy);">
                        Start or Allow Member Discussion
                    </h2>
                    <p class="author-text">
                        Configure the session topic, choose a book under discussion, and allow or restrict member microphones for low-data voice stability.
                    </p>

                    <form action="${pageContext.request.contextPath}/admin/dashboard" method="post" class="auth-form">
                        <input type="hidden" name="action" value="startDiscussion" />

                        <div class="form-group">
                            <label for="roomTitle">Discussion Topic / Room Title</label>
                            <input type="text"
                                   id="roomTitle"
                                   name="roomTitle"
                                   value="<c:out value='${room.title}' />"
                                   maxlength="200"
                                   required />
                        </div>

                        <div class="form-group">
                            <label for="bookId">Featured Book (Optional)</label>
                            <select id="bookId" name="bookId">
                                <option value="">— General Club Discussion —</option>
                                <c:forEach var="b" items="${books}">
                                    <option value="${b.id}" ${room.bookId eq b.id ? 'selected' : ''}>
                                        <c:out value="${b.title}" /> (by <c:out value="${b.author}" />)
                                    </option>
                                </c:forEach>
                            </select>
                        </div>

                        <div class="form-group">
                            <label style="display:flex; align-items:center; gap:0.5rem; cursor:pointer; font-weight:600;">
                                <input type="checkbox"
                                       name="allowMemberMics"
                                       value="true"
                                       ${room.allowMemberMics ? 'checked' : ''}
                                       style="width:auto; min-height:auto;" />
                                Allow members to turn microphones ON and speak live
                            </label>
                        </div>

                        <div class="book-card-actions">
                            <button type="submit" class="btn btn-gold btn-sm">
                                <c:out value="${room.status eq 'LIVE' ? 'Update & Keep Live' : 'Start & Allow Discussion'}" />
                            </button>
                            <a href="${pageContext.request.contextPath}/live-room" class="btn btn-navy btn-sm">
                                Join Live Room Now
                            </a>
                        </div>
                    </form>

                    <div class="card-footer-actions" style="margin-top: 1rem; padding-top: 0.9rem; border-top: 1px solid var(--border);">
                        <c:if test="${room.status eq 'LIVE'}">
                            <form action="${pageContext.request.contextPath}/admin/dashboard" method="post" class="inline-form">
                                <input type="hidden" name="action" value="stopDiscussion" />
                                <button type="submit" class="btn btn-outline-navy btn-sm">End Discussion</button>
                            </form>
                        </c:if>

                        <form action="${pageContext.request.contextPath}/admin/dashboard" method="post" class="inline-form">
                            <input type="hidden" name="action" value="toggleMemberMics" />
                            <button type="submit" class="btn btn-navy btn-sm">
                                <c:out value="${room.allowMemberMics ? 'Disable All Member Mics' : 'Allow All Member Mics'}" />
                            </button>
                        </form>
                    </div>
                </div>
            </div>

            <!-- Right: Live Room Roster & Individual Mic Permissions -->
            <aside class="sidebar-column">
                <div class="info-card">
                    <h3>Live Room Speakers (<c:out value="${participants.length}" />)</h3>
                    <p class="author-text">Grant or revoke speaking access per member.</p>

                    <c:choose>
                        <c:when test="${not empty participants}">
                            <ul class="fav-list">
                                <c:forEach var="m" items="${participants}">
                                    <li>
                                        <div style="display:flex; justify-content:space-between; align-items:center; gap:0.5rem; flex-wrap:wrap;">
                                            <div>
                                                <span class="fav-title"><c:out value="${m.fullName}" /></span>
                                                <span class="fav-sub">
                                                    <c:out value="${m.role}" />
                                                    <c:if test="${not empty m.regNo}"> &bull; <c:out value="${m.regNo}" /></c:if>
                                                    <c:if test="${m.handRaised}"> &bull; ✋ Raised Hand</c:if>
                                                    <c:if test="${m.canSpeak}"> &bull; Speaking Allowed</c:if>
                                                    <c:if test="${!m.canSpeak}"> &bull; Speaking Revoked</c:if>
                                                </span>
                                            </div>

                                            <c:if test="${m.userId ne sessionScope.userId}">
                                                <form action="${pageContext.request.contextPath}/admin/dashboard" method="post" class="inline-form">
                                                    <input type="hidden" name="action" value="setMemberSpeak" />
                                                    <input type="hidden" name="targetUserId" value="${m.userId}" />
                                                    <input type="hidden" name="canSpeak" value="${!m.canSpeak}" />
                                                    <button type="submit" class="btn btn-outline-navy btn-sm">
                                                        <c:out value="${m.canSpeak ? 'Revoke Mic' : 'Allow to Speak'}" />
                                                    </button>
                                                </form>
                                            </c:if>
                                        </div>
                                    </li>
                                </c:forEach>
                            </ul>
                        </c:when>
                        <c:otherwise>
                            <p class="muted-note">No members are currently in the live room.</p>
                        </c:otherwise>
                    </c:choose>
                </div>
            </aside>
        </section>
    </main>

    <footer class="footer">
        <div class="container footer-inner">
            <div class="footer-brand">
                <img src="${pageContext.request.contextPath}/img/logo.jpeg"
                     alt="UDOM Book Club Logo"
                     class="footer-logo" />
                <div>
                    <strong>UDOM Book Club</strong>
                    <span>University of Dodoma &bull; Today’s Readers Are Leaders of Tomorrow</span>
                </div>
            </div>
            <p class="footer-note">&copy; 2026 UDOM Book Club. All rights reserved.</p>
        </div>
    </footer>

</body>
</html>