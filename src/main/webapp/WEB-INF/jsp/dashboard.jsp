<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Member Dashboard — UDOM Book Club</title>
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
                    <span class="brand-sub">Member Reading Hub</span>
                </div>
            </a>

            <nav class="nav-links" aria-label="Dashboard Navigation">
                <a href="${pageContext.request.contextPath}/">Home</a>
                <a href="${pageContext.request.contextPath}/dashboard" class="active-link">Dashboard</a>
                <c:if test="${not empty sessionScope.userId}">
                    <a href="${pageContext.request.contextPath}/live-room" class="btn btn-gold btn-sm">Live Room</a>
                </c:if>
                <c:choose>
                    <c:when test="${not empty sessionScope.userId}">
                        <c:if test="${sessionScope.userRole eq 'ADMIN'}">
                            <a href="${pageContext.request.contextPath}/admin/books">Admin</a>
                        </c:if>
                        <a href="${pageContext.request.contextPath}/logout" class="btn btn-outline-navy btn-sm">Logout</a>
                    </c:when>
                    <c:otherwise>
                        <a href="${pageContext.request.contextPath}/login" class="btn btn-outline-navy btn-sm">Sign In</a>
                        <a href="${pageContext.request.contextPath}/register" class="btn btn-gold btn-sm">Join Club</a>
                    </c:otherwise>
                </c:choose>
            </nav>
        </div>
    </header>

    <main class="container dash-main">
        <c:if test="${not empty flashMessage}">
            <div class="alert-banner" role="status">
                <span><c:out value="${flashMessage}" /></span>
            </div>
        </c:if>

        <!-- 12-Hour Reading Reminder Banner -->
        <c:if test="${not empty reminderDueBooks}">
            <section class="reminder-banner" aria-label="12-Hour Reading Reminder">
                <div class="reminder-copy">
                    <span class="badge-gold">12-Hour Reading Reminder</span>
                    <h2>Time for Your Next Reading Session</h2>
                    <p>
                        You haven’t checked in on
                        <strong><c:out value="${reminderDueBooks[0].title}" /></strong>
                        for over 12 hours. Pick up from page <strong><c:out value="${reminderDueBooks[0].currentPage}" /></strong>
                        to keep your reading momentum going.
                    </p>
                </div>
                <a href="${pageContext.request.contextPath}/read?bookId=${reminderDueBooks[0].bookId}"
                   class="btn btn-gold">
                    Resume Reading
                </a>
            </section>
        </c:if>

        <!-- Welcome & Club Stats Row -->
        <section class="dash-top">
            <div class="welcome-card">
                <span class="eyebrow">Today’s Readers Are Leaders of Tomorrow</span>
                <c:choose>
                    <c:when test="${not empty sessionScope.userName}">
                        <h1>Welcome back, <c:out value="${sessionScope.userName}" /></h1>
                        <p class="dash-meta">
                            <c:if test="${not empty sessionScope.userRegNo}">
                                Reg No: <strong><c:out value="${sessionScope.userRegNo}" /></strong> &bull;
                            </c:if>
                            Role: <strong><c:out value="${sessionScope.userRole}" /></strong>
                        </p>
                    </c:when>
                    <c:otherwise>
                        <h1>UDOM Book Club Reading Hub</h1>
                        <p class="dash-meta">
                            Browse club titles or <a href="${pageContext.request.contextPath}/login" class="link-navy">sign in</a>
                            to save favorites, track reading progress, and get 12-hour reading reminders.
                        </p>
                    </c:otherwise>
                </c:choose>
            </div>

            <div class="stats-grid">
                <div class="stat-box">
                    <span class="stat-num"><c:out value="${currentlyReading.length}" /></span>
                    <span class="stat-label">Currently Reading</span>
                </div>
                <div class="stat-box">
                    <span class="stat-num"><c:out value="${completedCount}" /></span>
                    <span class="stat-label">Completed</span>
                </div>
                <div class="stat-box">
                    <span class="stat-num"><c:out value="${favoriteBooks.length}" /></span>
                    <span class="stat-label">Favorites</span>
                </div>
                <div class="stat-box">
                    <span class="stat-num"><c:out value="${catalogBooks.length}" /></span>
                    <span class="stat-label">Catalog Books</span>
                </div>
            </div>
        </section>

        <!-- Currently Reading Books -->
        <section class="dash-section" aria-labelledby="reading-heading">
            <div class="section-head">
                <div>
                    <h2 id="reading-heading">Current Books Being Read</h2>
                    <p>Your active in-browser reading sessions and saved page progress.</p>
                </div>
            </div>

            <c:choose>
                <c:when test="${not empty currentlyReading}">
                    <div class="reading-grid">
                        <c:forEach var="item" items="${currentlyReading}">
                            <article class="reading-card ${item.reminderDue ? 'card-due' : ''}">
                                <div class="reading-card-top">
                                    <span class="pill-tag"><c:out value="${item.fileFormat}" /></span>
                                    <c:if test="${item.reminderDue}">
                                        <span class="due-pill">12h+ Due</span>
                                    </c:if>
                                </div>
                                <h3><c:out value="${item.title}" /></h3>
                                <p class="author-text">by <c:out value="${item.author}" /></p>

                                <div class="progress-meta">
                                    <span>Page <c:out value="${item.currentPage}" /><c:if test="${not empty item.totalPages}"> of <c:out value="${item.totalPages}" /></c:if></span>
                                    <strong><c:out value="${item.progressPercent}" />%</strong>
                                </div>
                                <div class="progress-track" aria-hidden="true">
                                    <div class="progress-fill" style="width: ${item.progressPercent}%;"></div>
                                </div>

                                <c:if test="${not empty item.lastReadAt}">
                                    <p class="last-read-text">
                                        Last read: <fmt:formatDate value="${item.lastReadAt}" pattern="MMM dd, yyyy HH:mm" />
                                    </p>
                                </c:if>

                                <div class="card-footer-actions">
                                    <a href="${pageContext.request.contextPath}/read?bookId=${item.bookId}"
                                       class="btn btn-navy btn-sm">Continue Reading</a>
                                </div>
                            </article>
                        </c:forEach>
                    </div>
                </c:when>
                <c:otherwise>
                    <div class="empty-panel">
                        <p>You don’t have any books in progress right now. Pick a book from the club catalog below to start reading in your browser.</p>
                    </div>
                </c:otherwise>
            </c:choose>
        </section>

        <!-- Club Catalog + Book of the Month + Live Room + Club Info -->
        <section class="dash-layout-two-col">
            <div class="catalog-column">
                <div class="section-head">
                    <div>
                        <h2>Club Books Catalog</h2>
                        <p>Search or filter books curated for UDOM Book Club members.</p>
                    </div>
                </div>

                <form action="${pageContext.request.contextPath}/dashboard" method="get" class="filter-bar">
                    <input type="text"
                           name="q"
                           value="${searchQuery}"
                           placeholder="Search title, author, or category..."
                           aria-label="Search club books" />

                    <select name="categoryId" aria-label="Filter by category">
                        <option value="">All Categories</option>
                        <c:forEach var="cat" items="${categories}">
                            <option value="${cat.id}" ${selectedCategoryId eq cat.id ? 'selected' : ''}>
                                <c:out value="${cat.name}" />
                            </option>
                        </c:forEach>
                    </select>

                    <button type="submit" class="btn btn-gold btn-sm">Filter</button>
                    <a href="${pageContext.request.contextPath}/dashboard" class="btn btn-outline-navy btn-sm">Reset</a>
                </form>

                <c:choose>
                    <c:when test="${not empty catalogBooks}">
                        <div class="books-grid">
                            <c:forEach var="book" items="${catalogBooks}">
                                <article class="book-card">
                                    <div class="book-card-badges">
                                        <span class="pill-tag">
                                            <c:out value="${not empty book.categoryName ? book.categoryName : 'General'}" />
                                        </span>
                                        <span class="format-tag"><c:out value="${book.fileFormat}" /></span>
                                        <c:if test="${book.bookOfTheMonth}">
                                            <span class="botm-tag">Book of the Month</span>
                                        </c:if>
                                    </div>

                                    <h3><c:out value="${book.title}" /></h3>
                                    <p class="author-text">by <c:out value="${book.author}" /></p>
                                    <p class="book-synopsis"><c:out value="${book.synopsis}" /></p>

                                    <div class="book-card-actions">
                                        <a href="${pageContext.request.contextPath}/read?bookId=${book.id}"
                                           class="btn btn-navy btn-sm">Read</a>
                                        <a href="${pageContext.request.contextPath}/book?id=${book.id}"
                                           class="btn btn-outline-navy btn-sm">Details</a>

                                        <c:if test="${not empty sessionScope.userId}">
                                            <form action="${pageContext.request.contextPath}/dashboard" method="post" class="inline-form">
                                                <input type="hidden" name="action" value="toggleFavorite" />
                                                <input type="hidden" name="bookId" value="${book.id}" />
                                                <button type="submit" class="btn btn-gold btn-sm">
                                                    <c:out value="${book.isFavorite ? 'Saved' : 'Favorite'}" />
                                                </button>
                                            </form>
                                        </c:if>
                                    </div>
                                </article>
                            </c:forEach>
                        </div>
                    </c:when>
                    <c:otherwise>
                        <div class="empty-panel">
                            <p>No books matched your current filter. Try clearing the search box or category filter.</p>
                        </div>
                    </c:otherwise>
                </c:choose>
            </div>

            <!-- Right Sidebar: Live Room Card, Book of the Month, Favorites & Club Info -->
            <aside class="sidebar-column">
                <div class="info-card spotlight-sidebar">
                    <span class="badge-gold">Live Discussion Room</span>
                    <h3>UDOM Book Club Voice Circle</h3>
                    <p class="book-synopsis">
                        Join live low-data audio discussions, raise your hand, toggle your microphone or push-to-talk, and pin book page numbers in chat.
                    </p>
                    <div class="card-footer-actions">
                        <c:choose>
                            <c:when test="${not empty sessionScope.userId}">
                                <a href="${pageContext.request.contextPath}/live-room"
                                   class="btn btn-gold btn-sm">Enter Live Room</a>
                            </c:when>
                            <c:otherwise>
                                <a href="${pageContext.request.contextPath}/login?next=/live-room"
                                   class="btn btn-navy btn-sm">Sign In to Join Room</a>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <c:if test="${not empty bookOfTheMonth}">
                    <div class="info-card spotlight-sidebar">
                        <span class="badge-gold">Book of the Month</span>
                        <h3><c:out value="${bookOfTheMonth.title}" /></h3>
                        <p class="author-text">by <c:out value="${bookOfTheMonth.author}" /></p>
                        <p class="book-synopsis"><c:out value="${bookOfTheMonth.synopsis}" /></p>
                        <a href="${pageContext.request.contextPath}/read?bookId=${bookOfTheMonth.id}"
                           class="btn btn-navy btn-sm">Start Reading</a>
                    </div>
                </c:if>

                <div class="info-card">
                    <h3>Your Saved Favorites</h3>
                    <c:choose>
                        <c:when test="${not empty favoriteBooks}">
                            <ul class="fav-list">
                                <c:forEach var="fav" items="${favoriteBooks}">
                                    <li>
                                        <a href="${pageContext.request.contextPath}/read?bookId=${fav.id}" class="fav-title">
                                            <c:out value="${fav.title}" />
                                        </a>
                                        <span class="fav-sub"><c:out value="${fav.author}" /></span>
                                    </li>
                                </c:forEach>
                            </ul>
                        </c:when>
                        <c:otherwise>
                            <p class="muted-note">No favorite books saved yet.</p>
                        </c:otherwise>
                    </c:choose>
                </div>

                <div class="info-card club-info-card">
                    <div class="club-info-header">
                        <img src="${pageContext.request.contextPath}/img/logo.jpeg"
                             alt="UDOM Book Club Crest"
                             class="mini-crest" />
                        <div>
                            <h3>UDOM Book Club Info</h3>
                            <span>University of Dodoma</span>
                        </div>
                    </div>
                    <ul class="club-points">
                        <li><strong>In-Browser Reader:</strong> Read PDF &amp; EPUB titles directly without external software.</li>
                        <li><strong>Auto Progress:</strong> Your last page and completion % save automatically.</li>
                        <li><strong>12-Hour Habit Nudges:</strong> Gentle reminders every 12 hours when a book is still in progress.</li>
                        <li><strong>Community Spirit:</strong> Today’s readers are leaders of tomorrow.</li>
                    </ul>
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