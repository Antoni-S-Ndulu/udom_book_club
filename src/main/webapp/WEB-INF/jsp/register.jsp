<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Join UDOM Book Club — Sign Up</title>
    <link rel="icon" href="${pageContext.request.contextPath}/img/logo.jpeg" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/landing.css" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/auth.css" />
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
                    <span class="brand-sub">University of Dodoma</span>
                </div>
            </a>

            <nav class="nav-links" aria-label="Primary Navigation">
                <a href="${pageContext.request.contextPath}/books">Catalog</a>
                <a href="${pageContext.request.contextPath}/login" class="btn btn-outline-navy btn-sm">Sign In</a>
            </nav>
        </div>
    </header>

    <main class="auth-main">
        <div class="container auth-container">
            <section class="auth-card">
                <div class="auth-header">
                    <img src="${pageContext.request.contextPath}/img/logo.jpeg"
                         alt="UDOM Book Club Emblem"
                         class="auth-logo" />
                    <span class="eyebrow">Today’s Readers Are Leaders of Tomorrow</span>
                    <h1>Create Your Account</h1>
                    <p>Join the UDOM Book Club digital library, track your reading progress, and get 12-hour reading reminders.</p>
                </div>

                <c:if test="${not empty errorMessage}">
                    <div class="auth-error" role="alert">
                        <c:out value="${errorMessage}" />
                    </div>
                </c:if>

                <form action="${pageContext.request.contextPath}/register" method="post" class="auth-form" novalidate>
                    <div class="form-group">
                        <label for="fullName">Full Name</label>
                        <input type="text"
                               id="fullName"
                               name="fullName"
                               value="<c:out value='${formFullName}' />"
                               placeholder="e.g., Amina Hassan"
                               required
                               maxlength="200" />
                    </div>

                    <div class="form-group">
                        <label for="regNo">University Registration Number (Reg No)</label>
                        <input type="text"
                               id="regNo"
                               name="regNo"
                               value="<c:out value='${formRegNo}' />"
                               placeholder="e.g., T23-03-12345"
                               maxlength="60" />
                        <small class="field-hint">Enter your UDOM registration number (if applicable).</small>
                    </div>

                    <div class="form-group">
                        <label for="email">Email Address</label>
                        <input type="email"
                               id="email"
                               name="email"
                               value="<c:out value='${formEmail}' />"
                               placeholder="you@udom.ac.tz"
                               required
                               maxlength="255" />
                    </div>

                    <div class="form-group">
                        <label for="password">Password</label>
                        <input type="password"
                               id="password"
                               name="password"
                               placeholder="At least 8 characters"
                               required
                               minlength="8" />
                        <small class="field-hint">Use at least 8 characters. Passwords are encrypted with BCrypt.</small>
                    </div>

                    <div class="form-group">
                        <label for="confirmPassword">Confirm Password</label>
                        <input type="password"
                               id="confirmPassword"
                               name="confirmPassword"
                               placeholder="Re-enter your password"
                               required
                               minlength="8" />
                    </div>

                    <button type="submit" class="btn btn-gold auth-submit">Create Account</button>
                </form>

                <div class="auth-footer-link">
                    Already have an account?
                    <a href="${pageContext.request.contextPath}/login">Sign in here</a>
                </div>
            </section>
        </div>
    </main>

</body>
</html>