<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Sign In — UDOM Book Club</title>
    <link rel="icon" href="${pageContext.request.contextPath}/img/logo.jpeg" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/landing.css" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/auth.css" />
</head>
<body class="page-body">

    <main class="auth-main">
        <div class="auth-container">
            <div class="auth-card">
                <div class="auth-header">
                    <a href="${pageContext.request.contextPath}/" class="auth-brand-link">
                        <img src="${pageContext.request.contextPath}/img/logo.jpeg"
                             alt="UDOM Book Club Logo"
                             class="auth-logo" />
                    </a>
                    <h1>Member Sign In</h1>
                    <p>Sign in with your email address or UDOM registration number to access your library and reading progress.</p>
                </div>

                <c:if test="${not empty flashMessage}">
                    <div class="auth-alert auth-alert-info" role="status">
                        <c:out value="${flashMessage}" />
                    </div>
                </c:if>

                <c:if test="${not empty errorMessage}">
                    <div class="auth-alert auth-alert-error" role="alert">
                        <c:out value="${errorMessage}" />
                    </div>
                </c:if>

                <form action="${pageContext.request.contextPath}/login" method="post" class="auth-form" novalidate>
                    <c:if test="${not empty nextUrl}">
                        <input type="hidden" name="next" value="<c:out value='${nextUrl}' />" />
                    </c:if>

                    <div class="form-group">
                        <label for="loginId">Email or Registration Number</label>
                        <input type="text"
                               id="loginId"
                               name="loginId"
                               value="<c:out value='${formLoginId}' />"
                               placeholder="e.g. member@udom.ac.tz or T/UDOM/2024/12345"
                               autocomplete="username"
                               required />
                    </div>

                    <div class="form-group">
                        <label for="password">Password</label>
                        <input type="password"
                               id="password"
                               name="password"
                               placeholder="Enter your password"
                               autocomplete="current-password"
                               required />
                    </div>

                    <button type="submit" class="btn btn-gold btn-auth-submit">Sign In to Club</button>
                </form>

                <div class="auth-footer">
                    <p>New to UDOM Book Club?
                        <a href="${pageContext.request.contextPath}/register">Create an account</a>
                    </p>
                    <p>
                        <a href="${pageContext.request.contextPath}/">Back to Home</a>
                    </p>
                </div>
            </div>
        </div>
    </main>

</body>
</html>