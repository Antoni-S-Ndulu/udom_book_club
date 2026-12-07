<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>UDOM Book Club — Web E-Library &amp; Digital Reader</title>
    <link rel="icon" href="${pageContext.request.contextPath}/img/logo.jpeg" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/landing.css" />
</head>
<body class="page-body">

    <!-- Top Navigation Bar -->
    <header class="navbar">
        <div class="container nav-inner">
            <a href="${pageContext.request.contextPath}/" class="brand-box">
                <img src="${pageContext.request.contextPath}/img/logo.jpeg"
                     alt="UDOM Book Club Logo"
                     class="nav-logo" />
                <div class="brand-titles">
                    <span class="brand-name">UDOM Book Club</span>
                    <span class="brand-sub">University of Dodoma</span>
                </div>
            </a>

            <nav class="nav-links" aria-label="Primary Navigation">
                <a href="${pageContext.request.contextPath}/books">Catalog</a>
                <a href="#how-it-works">How It Works</a>
                <c:choose>
                    <c:when test="${not empty sessionScope.loggedInUser}">
                        <a href="${pageContext.request.contextPath}/dashboard">My Library</a>
                        <c:if test="${sessionScope.loggedInUser.role eq 'ADMIN'}">
                            <a href="${pageContext.request.contextPath}/admin/books">Admin</a>
                        </c:if>
                        <a href="${pageContext.request.contextPath}/logout" class="btn btn-outline-navy">Logout</a>
                    </c:when>
                    <c:otherwise>
                        <a href="${pageContext.request.contextPath}/login" class="btn btn-outline-navy">Sign In</a>
                        <a href="${pageContext.request.contextPath}/register" class="btn btn-gold">Join Club</a>
                    </c:otherwise>
                </c:choose>
            </nav>
        </div>
    </header>

    <!-- Optional Feedback Banner -->
    <c:if test="${not empty flashMessage}">
        <div class="container">
            <div class="alert-banner" role="status">
                <span><c:out value="${flashMessage}" /></span>
            </div>
        </div>
    </c:if>

    <main>
        <!-- Hero Section -->
        <section class="hero">
            <div class="container hero-grid">
                <div class="hero-copy">
                    <span class="eyebrow">Today’s Readers Are Leaders of Tomorrow</span>
                    <h1>Read Together. Grow Every Day at UDOM.</h1>
                    <p class="hero-lead">
                        Access curated PDF and EPUB books directly in your browser, save favorites,
                        pick up right where you left off, and stay on track with gentle 12-hour
                        reading reminders.
                    </p>

                    <!-- Quick Catalog Search -->
                    <form action="${pageContext.request.contextPath}/books" method="get" class="hero-search">
                        <input type="text"
                               name="q"
                               placeholder="Search by book title, author, or category..."
                               aria-label="Search books" />
                        <button type="submit" class="btn btn-gold">Search Library</button>
                    </form>

                    <div class="hero-actions">
                        <a href="${pageContext.request.contextPath}/books" class="btn btn-navy">Browse Books</a>
                        <a href="${pageContext.request.contextPath}/register" class="btn btn-outline-navy">Create Account</a>
                    </div>
                </div>

                <!-- Featured Club Emblem & Book Spotlight Card -->
                <aside class="hero-card">
                    <div class="emblem-stage">
                        <img src="${pageContext.request.contextPath}/img/logo.jpeg"
                             alt="UDOM Book Club Emblem"
                             class="hero-emblem" />
                    </div>
                    <div class="spotlight-box">
                        <span class="badge-gold">Featured Pick</span>
                        <c:choose>
                            <c:when test="${not empty featuredBook}">
                                <h2><c:out value="${featuredBook.title}" /></h2>
                                <p class="author-line">by <c:out value="${featuredBook.author}" /></p>
                                <p class="synopsis-snippet"><c:out value="${featuredBook.synopsis}" /></p>
                                <div class="card-actions">
                                    <a href="${pageContext.request.contextPath}/read?bookId=${featuredBook.id}"
                                       class="btn btn-navy btn-sm">Read in Browser</a>
                                    <a href="${pageContext.request.contextPath}/book?id=${featuredBook.id}"
                                       class="btn btn-outline-navy btn-sm">Details</a>
                                </div>
                            </c:when>
                            <c:otherwise>
                                <h2>Explore the UDOM Reading List</h2>
                                <p class="synopsis-snippet">
                                    Open any PDF or EPUB book right inside your browser—no extra
                                    software required—and track your page progress automatically.
                                </p>
                                <a href="${pageContext.request.contextPath}/books" class="btn btn-navy btn-sm">
                                    Open Catalog
                                </a>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </aside>
            </div>
        </section>

        <!-- Core Features Grid -->
        <section id="how-it-works" class="section">
            <div class="container">
                <div class="section-header">
                    <h2>Built for Consistent Reading</h2>
                    <p>Everything UDOM Book Club members need to discover, read, and finish great books.</p>
                </div>

                <div class="features-grid">
                    <article class="feature-card">
                        <div class="feature-num">01</div>
                        <h3>In-Browser PDF &amp; EPUB Reader</h3>
                        <p>
                            Read directly inside your web browser with fast streaming—no need to
                            download heavy files or rely on external reader apps.
                        </p>
                    </article>

                    <article class="feature-card">
                        <div class="feature-num">02</div>
                        <h3>Automatic Progress &amp; 12h Reminders</h3>
                        <p>
                            Your last page is saved automatically so you can resume anytime, with
                            reminders every 12 hours when you haven’t checked in yet.
                        </p>
                    </article>

                    <article class="feature-card">
                        <div class="feature-num">03</div>
                        <h3>Personal Favorites &amp; Dashboard</h3>
                        <p>
                            Bookmark favorite titles, view books you are currently reading, and
                            filter the library by category or keyword.
                        </p>
                    </article>
                </div>
            </div>
        </section>

        <!-- Categories Preview Strip -->
        <section class="section section-alt">
            <div class="container">
                <div class="section-header-inline">
                    <div>
                        <h2>Browse by Category</h2>
                        <p>Jump straight into topics curated for the club.</p>
                    </div>
                    <a href="${pageContext.request.contextPath}/books" class="link-navy">View all books &rarr;</a>
                </div>

                <div class="category-pills">
                    <c:choose>
                        <c:when test="${not empty categories}">
                            <c:forEach var="cat" items="${categories}">
                                <a href="${pageContext.request.contextPath}/books?categoryId=${cat.id}"
                                   class="category-pill">
                                    <c:out value="${cat.name}" />
                                </a>
                            </c:forEach>
                        </c:when>
                        <c:otherwise>
                            <a href="${pageContext.request.contextPath}/books?q=Leadership" class="category-pill">Leadership</a>
                            <a href="${pageContext.request.contextPath}/books?q=Literature" class="category-pill">Literature</a>
                            <a href="${pageContext.request.contextPath}/books?q=Technology" class="category-pill">Technology</a>
                            <a href="${pageContext.request.contextPath}/books?q=Personal+Growth" class="category-pill">Personal Growth</a>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>
        </section>
    </main>

    <!-- Footer -->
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