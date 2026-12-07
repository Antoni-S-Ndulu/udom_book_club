<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />
    <meta name="theme-color" content="#0f2342" />
    <title>Live Discussion Room — UDOM Book Club</title>
    <link rel="icon" href="${pageContext.request.contextPath}/img/logo.jpeg" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/landing.css" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/dashboard.css" />
    <style>
        :root {
            --lr-surface: #ffffff;
            --lr-surface-soft: #f7f9fc;
            --lr-border: rgba(15, 35, 66, 0.12);
            --lr-navy: #0f2342;
            --lr-gold: #d49b1a;
            --lr-gold-soft: rgba(212, 155, 26, 0.14);
            --lr-live: #16a34a;
            --lr-live-soft: rgba(22, 163, 74, 0.12);
            --lr-muted: #5b677a;
            --lr-radius: 16px;
        }

        .lr-shell {
            padding-top: 1rem;
            padding-bottom: 2.5rem;
        }

        /* Upper Pop-Up Notification Toast */
        .lr-top-toast {
            position: fixed;
            top: 0.85rem;
            left: 50%;
            transform: translate(-50%, -140%);
            width: min(94vw, 520px);
            z-index: 9999;
            background: #0f2342;
            color: #ffffff;
            border: 1.5px solid #d49b1a;
            border-radius: 14px;
            padding: 0.75rem 0.95rem;
            box-shadow: 0 14px 34px rgba(15, 35, 66, 0.28);
            display: flex;
            align-items: flex-start;
            justify-content: space-between;
            gap: 0.65rem;
            opacity: 0;
            pointer-events: none;
            transition: transform 0.28s cubic-bezier(0.22, 1, 0.36, 1), opacity 0.22s ease;
        }

        .lr-top-toast.is-visible {
            transform: translate(-50%, 0);
            opacity: 1;
            pointer-events: auto;
        }

        .lr-toast-content {
            min-width: 0;
            flex: 1;
        }

        .lr-toast-title {
            display: flex;
            align-items: center;
            gap: 0.4rem;
            font-size: 0.78rem;
            font-weight: 800;
            text-transform: uppercase;
            letter-spacing: 0.04em;
            color: #f4be3b;
        }

        .lr-toast-preview {
            margin-top: 0.2rem;
            font-size: 0.88rem;
            line-height: 1.35;
            color: #ffffff;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .lr-toast-close {
            background: rgba(255, 255, 255, 0.12);
            color: #ffffff;
            border: none;
            border-radius: 8px;
            width: 28px;
            height: 28px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            cursor: pointer;
            flex-shrink: 0;
        }

        .nav-inner {
            gap: 0.65rem;
            flex-wrap: wrap;
        }

        .nav-links {
            display: flex;
            align-items: center;
            gap: 0.5rem;
            flex-wrap: wrap;
        }

        .nav-links a {
            display: inline-flex;
            align-items: center;
            gap: 0.35rem;
            min-height: 38px;
            padding: 0.35rem 0.7rem;
            border-radius: 999px;
            font-size: 0.875rem;
            text-decoration: none;
        }

        .lr-hero {
            position: relative;
            overflow: hidden;
            background: linear-gradient(155deg, #ffffff 0%, #f5f8fd 100%);
            border: 1px solid var(--lr-border);
            border-radius: var(--lr-radius);
            padding: 1.15rem;
            box-shadow: 0 10px 28px rgba(15, 35, 66, 0.06);
            margin-bottom: 1.1rem;
        }

        .lr-hero::before {
            content: "";
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            height: 4px;
            background: linear-gradient(90deg, var(--lr-navy), var(--lr-gold), var(--lr-navy));
        }

        .lr-status-row {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            justify-content: space-between;
            gap: 0.5rem;
            margin-bottom: 0.65rem;
        }

        .lr-status-pill {
            display: inline-flex;
            align-items: center;
            gap: 0.45rem;
            padding: 0.3rem 0.75rem;
            border-radius: 999px;
            font-size: 0.75rem;
            font-weight: 700;
            letter-spacing: 0.04em;
            text-transform: uppercase;
            background: var(--lr-gold-soft);
            color: var(--lr-navy);
            border: 1px solid rgba(212, 155, 26, 0.35);
        }

        .lr-status-pill.is-live {
            background: var(--lr-live-soft);
            color: #14532d;
            border-color: rgba(22, 163, 74, 0.35);
        }

        .lr-pulse-dot {
            width: 8px;
            height: 8px;
            border-radius: 50%;
            background: var(--lr-muted);
        }

        .lr-status-pill.is-live .lr-pulse-dot {
            background: var(--lr-live);
            box-shadow: 0 0 0 0 rgba(22, 163, 74, 0.65);
            animation: lrPulse 1.7s infinite;
        }

        @keyframes lrPulse {
            0% { box-shadow: 0 0 0 0 rgba(22, 163, 74, 0.65); }
            70% { box-shadow: 0 0 0 8px rgba(22, 163, 74, 0); }
            100% { box-shadow: 0 0 0 0 rgba(22, 163, 74, 0); }
        }

        .lr-data-chip {
            display: inline-flex;
            align-items: center;
            gap: 0.35rem;
            font-size: 0.75rem;
            color: var(--lr-muted);
            background: #fff;
            border: 1px solid var(--lr-border);
            padding: 0.25rem 0.65rem;
            border-radius: 999px;
        }

        .lr-title {
            margin: 0.15rem 0 0.4rem;
            font-size: 1.35rem;
            line-height: 1.25;
            color: var(--lr-navy);
        }

        .lr-meta-badges {
            display: flex;
            flex-wrap: wrap;
            gap: 0.45rem;
            margin-top: 0.45rem;
        }

        .lr-meta-badge {
            display: inline-flex;
            align-items: center;
            gap: 0.35rem;
            font-size: 0.8rem;
            color: var(--lr-navy);
            background: var(--lr-surface-soft);
            border: 1px solid var(--lr-border);
            padding: 0.3rem 0.65rem;
            border-radius: 10px;
        }

        .lr-hands-banner {
            margin-top: 0.85rem;
            padding: 0.7rem 0.85rem;
            border-radius: 12px;
            background: linear-gradient(135deg, rgba(212, 155, 26, 0.16), rgba(212, 155, 26, 0.06));
            border: 1.5px solid rgba(212, 155, 26, 0.55);
        }

        .lr-hands-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 0.5rem;
            font-size: 0.78rem;
            font-weight: 800;
            text-transform: uppercase;
            letter-spacing: 0.04em;
            color: #7c4d00;
            margin-bottom: 0.45rem;
        }

        .lr-hands-chips {
            display: flex;
            flex-wrap: wrap;
            gap: 0.4rem;
        }

        .lr-hand-chip {
            display: inline-flex;
            align-items: center;
            gap: 0.35rem;
            padding: 0.28rem 0.7rem;
            border-radius: 999px;
            font-size: 0.82rem;
            font-weight: 700;
            background: #d49b1a;
            color: #0f2342;
            box-shadow: 0 2px 8px rgba(212, 155, 26, 0.35);
            animation: lrHandPop 0.22s ease-out;
        }

        @keyframes lrHandPop {
            from { transform: scale(0.92); opacity: 0.6; }
            to { transform: scale(1); opacity: 1; }
        }

        .lr-admin-bar {
            display: grid;
            grid-template-columns: 1fr;
            gap: 0.5rem;
            margin-top: 0.9rem;
            padding-top: 0.9rem;
            border-top: 1px dashed var(--lr-border);
        }

        .lr-controls-grid {
            display: grid;
            grid-template-columns: 1fr;
            gap: 0.55rem;
            margin-top: 0.95rem;
            padding-top: 0.95rem;
            border-top: 1px solid var(--lr-border);
        }

        .lr-controls-grid .btn,
        .lr-admin-bar .btn {
            width: 100%;
            min-height: 44px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 0.45rem;
            border-radius: 12px;
            font-weight: 600;
            transition: transform 0.12s ease, box-shadow 0.18s ease, background-color 0.18s ease;
        }

        .lr-controls-grid .btn:active:not(:disabled),
        .lr-admin-bar .btn:active:not(:disabled) {
            transform: scale(0.98);
        }

        #liveMicBtn.is-hot,
        #pttBtn.is-talking,
        #raiseHandBtn.is-raised {
            box-shadow: 0 0 0 4px rgba(212, 155, 26, 0.32);
        }

        .lr-status-bar {
            margin-top: 0.75rem;
            padding: 0.6rem 0.8rem;
            border-radius: 12px;
            background: var(--lr-surface-soft);
            border: 1px solid var(--lr-border);
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 0.6rem;
            font-size: 0.82rem;
            color: var(--lr-muted);
        }

        .lr-status-left {
            display: flex;
            align-items: center;
            gap: 0.45rem;
        }

        .lr-eq-bars {
            display: inline-flex;
            align-items: flex-end;
            gap: 2px;
            height: 14px;
            flex-shrink: 0;
        }

        .lr-eq-bars span {
            width: 3px;
            height: 4px;
            border-radius: 2px;
            background: var(--lr-muted);
            transition: height 0.2s ease, background-color 0.2s ease;
        }

        .lr-eq-bars.is-active span {
            background: var(--lr-live);
            animation: lrEq 0.8s ease-in-out infinite;
        }

        .lr-eq-bars.is-active span:nth-child(2) { animation-delay: 0.15s; height: 11px; }
        .lr-eq-bars.is-active span:nth-child(3) { animation-delay: 0.3s; height: 7px; }
        .lr-eq-bars.is-active span:nth-child(4) { animation-delay: 0.45s; height: 13px; }

        @keyframes lrEq {
            0%, 100% { height: 4px; }
            50% { height: 14px; }
        }

        .lr-grid {
            display: grid;
            grid-template-columns: 1fr;
            gap: 1.1rem;
        }

        .lr-card {
            background: var(--lr-surface);
            border: 1px solid var(--lr-border);
            border-radius: var(--lr-radius);
            padding: 1.1rem;
            box-shadow: 0 6px 20px rgba(15, 35, 66, 0.04);
        }

        .lr-card-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 0.5rem;
            margin-bottom: 0.25rem;
        }

        .lr-card-title {
            margin: 0;
            font-size: 1.05rem;
            display: inline-flex;
            align-items: center;
            gap: 0.45rem;
            color: var(--lr-navy);
        }

        .lr-count-badge {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            min-width: 26px;
            height: 26px;
            padding: 0 0.5rem;
            border-radius: 999px;
            font-size: 0.78rem;
            font-weight: 700;
            background: var(--lr-navy);
            color: #fff;
        }

        .lr-chat-feed {
            max-height: 380px;
            overflow-y: auto;
            padding: 0.25rem 0.2rem 0.25rem 0;
            margin: 0.75rem 0 0.85rem;
            -webkit-overflow-scrolling: touch;
        }

        .lr-chat-list {
            display: flex;
            flex-direction: column;
            gap: 0.65rem;
            padding: 0;
            margin: 0;
            list-style: none;
        }

        .lr-chat-item {
            position: relative;
            background: var(--lr-surface-soft);
            border: 1px solid var(--lr-border);
            border-left: 3px solid var(--lr-navy);
            border-radius: 12px;
            padding: 0.65rem 0.8rem;
            touch-action: pan-y;
            user-select: none;
            transition: transform 0.16s ease, box-shadow 0.16s ease;
        }

        .lr-chat-item.is-swipe-ready {
            box-shadow: 0 6px 18px rgba(212, 155, 26, 0.25);
            border-color: rgba(212, 155, 26, 0.65);
        }

        .lr-chat-meta {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            justify-content: space-between;
            gap: 0.35rem;
        }

        .lr-chat-meta-left {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            gap: 0.35rem;
        }

        .lr-reply-trigger {
            background: transparent;
            border: 1px solid var(--lr-border);
            color: var(--lr-navy);
            border-radius: 999px;
            padding: 0.16rem 0.55rem;
            font-size: 0.72rem;
            font-weight: 600;
            cursor: pointer;
            display: inline-flex;
            align-items: center;
            gap: 0.25rem;
        }

        .lr-reply-trigger:hover {
            background: var(--lr-gold-soft);
            border-color: rgba(212, 155, 26, 0.45);
        }

        .lr-quoted-box {
            margin-top: 0.35rem;
            padding: 0.4rem 0.6rem;
            border-radius: 8px;
            background: rgba(15, 35, 66, 0.05);
            border-left: 3px solid var(--lr-gold);
            font-size: 0.78rem;
            color: var(--lr-muted);
        }

        .lr-quoted-sender {
            font-weight: 700;
            color: var(--lr-navy);
            display: block;
            margin-bottom: 0.1rem;
        }

        .lr-page-chip {
            display: inline-flex;
            align-items: center;
            gap: 0.25rem;
            padding: 0.15rem 0.5rem;
            border-radius: 999px;
            font-size: 0.72rem;
            font-weight: 700;
            background: var(--lr-gold-soft);
            color: #8a5d00;
            border: 1px solid rgba(212, 155, 26, 0.35);
        }

        .lr-chat-body {
            margin-top: 0.35rem;
            color: var(--text);
            font-size: 0.92rem;
            line-height: 1.45;
            word-break: break-word;
        }

        /* Media / Image / PDF Attachment Card inside Message */
        .lr-attachment-box {
            margin-top: 0.5rem;
            padding: 0.55rem 0.7rem;
            border-radius: 10px;
            background: #ffffff;
            border: 1px solid var(--lr-border);
        }

        .lr-attachment-img {
            display: block;
            max-width: 100%;
            max-height: 220px;
            border-radius: 8px;
            object-fit: contain;
            margin-bottom: 0.45rem;
            background: var(--lr-surface-soft);
        }

        .lr-attachment-pdf-badge {
            display: inline-flex;
            align-items: center;
            gap: 0.3rem;
            font-size: 0.72rem;
            font-weight: 800;
            text-transform: uppercase;
            padding: 0.15rem 0.45rem;
            border-radius: 6px;
            background: rgba(220, 38, 38, 0.12);
            color: #991b1b;
            margin-right: 0.35rem;
        }

        .lr-attachment-footer {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            justify-content: space-between;
            gap: 0.45rem;
            font-size: 0.8rem;
        }

        .lr-download-link {
            display: inline-flex;
            align-items: center;
            gap: 0.3rem;
            padding: 0.25rem 0.6rem;
            border-radius: 8px;
            background: var(--lr-navy);
            color: #ffffff;
            text-decoration: none;
            font-size: 0.75rem;
            font-weight: 600;
        }

        /* Active Reply Bar above Composer */
        .lr-reply-banner {
            display: none;
            align-items: center;
            justify-content: space-between;
            gap: 0.5rem;
            padding: 0.5rem 0.75rem;
            margin-bottom: 0.55rem;
            border-radius: 10px;
            background: var(--lr-gold-soft);
            border-left: 3px solid var(--lr-gold);
            font-size: 0.82rem;
            color: var(--lr-navy);
        }

        .lr-reply-banner.is-active {
            display: flex;
        }

        .lr-reply-banner-text {
            min-width: 0;
            flex: 1;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .lr-reply-cancel {
            background: transparent;
            border: none;
            color: var(--lr-navy);
            font-weight: 700;
            cursor: pointer;
            padding: 0.2rem 0.45rem;
            border-radius: 6px;
        }

        .lr-chat-form {
            display: grid;
            grid-template-columns: 1fr;
            gap: 0.55rem;
        }

        .lr-chat-inputs {
            display: grid;
            grid-template-columns: 1fr 86px;
            gap: 0.5rem;
        }

        .lr-media-row {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            justify-content: space-between;
            gap: 0.5rem;
            font-size: 0.78rem;
            color: var(--lr-muted);
        }

        .lr-file-label {
            display: inline-flex;
            align-items: center;
            gap: 0.35rem;
            min-height: 36px;
            padding: 0.3rem 0.7rem;
            border-radius: 10px;
            background: var(--lr-surface-soft);
            border: 1px dashed rgba(15, 35, 66, 0.28);
            color: var(--lr-navy);
            font-weight: 600;
            cursor: pointer;
        }

        .lr-chat-form input[type="text"],
        .lr-chat-form input[type="number"] {
            min-height: 44px;
            border-radius: 12px;
            border: 1px solid var(--lr-border);
            padding: 0.55rem 0.75rem;
            font-size: 0.92rem;
            background: #fff;
        }

        .lr-chat-form button[type="submit"] {
            min-height: 44px;
            border-radius: 12px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 0.4rem;
            font-weight: 600;
        }

        .lr-peer-list {
            display: flex;
            flex-direction: column;
            gap: 0.55rem;
            padding: 0;
            margin: 0.75rem 0 0;
            list-style: none;
        }

        .lr-peer-item {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 0.6rem;
            padding: 0.65rem 0.75rem;
            border-radius: 12px;
            background: var(--lr-surface-soft);
            border: 1px solid var(--lr-border);
            transition: background-color 0.18s ease, border-color 0.18s ease, box-shadow 0.18s ease;
        }

        .lr-peer-item.is-hand-raised {
            background: linear-gradient(135deg, rgba(212, 155, 26, 0.18), rgba(212, 155, 26, 0.06));
            border-color: #d49b1a;
            box-shadow: 0 4px 14px rgba(212, 155, 26, 0.2);
        }

        .lr-peer-left {
            display: flex;
            align-items: center;
            gap: 0.65rem;
            min-width: 0;
        }

        .lr-avatar {
            width: 36px;
            height: 36px;
            border-radius: 50%;
            background: linear-gradient(135deg, var(--lr-navy), #24477a);
            color: #fff;
            font-weight: 700;
            font-size: 0.85rem;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
        }

        .lr-peer-item.is-hand-raised .lr-avatar {
            background: linear-gradient(135deg, #d49b1a, #b47d08);
            color: #0f2342;
        }

        .lr-peer-text {
            display: flex;
            flex-direction: column;
            min-width: 0;
        }

        .lr-peer-name-row {
            display: flex;
            align-items: center;
            gap: 0.4rem;
            flex-wrap: wrap;
        }

        .lr-peer-text .fav-title {
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .lr-raised-badge {
            display: none;
            align-items: center;
            gap: 0.25rem;
            padding: 0.14rem 0.5rem;
            border-radius: 999px;
            font-size: 0.7rem;
            font-weight: 800;
            background: #d49b1a;
            color: #0f2342;
        }

        .lr-peer-item.is-hand-raised .lr-raised-badge {
            display: inline-flex;
        }

        .lr-icon {
            width: 16px;
            height: 16px;
            flex-shrink: 0;
        }

        .lr-icon-sm {
            width: 14px;
            height: 14px;
            flex-shrink: 0;
        }

        @media (min-width: 640px) {
            .lr-shell {
                padding-top: 1.5rem;
            }

            .lr-hero,
            .lr-card {
                padding: 1.35rem;
            }

            .lr-title {
                font-size: 1.6rem;
            }

            .lr-admin-bar {
                display: flex;
                flex-wrap: wrap;
                align-items: center;
            }

            .lr-admin-bar .btn {
                width: auto;
            }

            .lr-controls-grid {
                display: flex;
                flex-wrap: wrap;
                align-items: center;
            }

            .lr-controls-grid .btn {
                width: auto;
            }

            .lr-chat-form {
                grid-template-columns: 1fr auto;
                align-items: center;
            }

            .lr-chat-inputs {
                grid-template-columns: 1fr 96px;
            }

            .lr-media-row {
                grid-column: 1 / -1;
            }
        }

        @media (min-width: 960px) {
            .lr-grid {
                grid-template-columns: minmax(0, 1.55fr) minmax(300px, 1fr);
                gap: 1.35rem;
                align-items: start;
            }
        }
    </style>
</head>
<body class="page-body">

    <!-- Upper Pop-Up Notification Banner -->
    <div id="topChatToast" class="lr-top-toast" role="alert" aria-live="assertive">
        <div class="lr-toast-content">
            <div class="lr-toast-title" id="topChatToastTitle">New Room Message</div>
            <div class="lr-toast-preview" id="topChatToastPreview"></div>
        </div>
        <button type="button" id="topChatToastClose" class="lr-toast-close" aria-label="Dismiss notification">&times;</button>
    </div>

    <header class="navbar">
        <div class="container nav-inner">
            <a href="${pageContext.request.contextPath}/" class="brand-box">
                <img src="${pageContext.request.contextPath}/img/logo.jpeg"
                     alt="UDOM Book Club Logo"
                     class="nav-logo" />
                <div class="brand-titles">
                    <span class="brand-name">UDOM Book Club</span>
                    <span class="brand-sub">Live Voice Circle &bull; Low-Data Audio</span>
                </div>
            </a>

            <nav class="nav-links" aria-label="Primary Navigation">
                <a href="${pageContext.request.contextPath}/dashboard">
                    <svg class="lr-icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                        <rect x="3" y="3" width="7" height="9" rx="1.5"/><rect x="14" y="3" width="7" height="5" rx="1.5"/>
                        <rect x="14" y="12" width="7" height="9" rx="1.5"/><rect x="3" y="16" width="7" height="5" rx="1.5"/>
                    </svg>
                    <span>Dashboard</span>
                </a>
                <a href="${pageContext.request.contextPath}/live-room" class="active-link">
                    <svg class="lr-icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                        <path d="M12 3a3 3 0 0 0-3 3v6a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3Z"/>
                        <path d="M19 10v2a7 7 0 0 1-14 0v-2"/><line x1="12" y1="19" x2="12" y2="22"/>
                    </svg>
                    <span>Live Room</span>
                </a>
                <a href="${pageContext.request.contextPath}/logout" class="btn btn-outline-navy btn-sm">
                    <svg class="lr-icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                        <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>
                        <polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/>
                    </svg>
                    <span>Logout</span>
                </a>
            </nav>
        </div>
    </header>

    <main class="container dash-main lr-shell">
        <c:if test="${not empty flashMessage}">
            <div class="alert-banner" role="status" style="display:flex; align-items:center; gap:0.5rem;">
                <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                    <circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/>
                </svg>
                <span><c:out value="${flashMessage}" /></span>
            </div>
        </c:if>

        <!-- Room Status & Live Controls -->
        <section class="lr-hero">
            <div class="lr-status-row">
                <span class="lr-status-pill ${room.status eq 'LIVE' ? 'is-live' : ''}">
                    <span class="lr-pulse-dot" aria-hidden="true"></span>
                    <span>Status: <c:out value="${room.status}" /></span>
                </span>

                <span class="lr-data-chip">
                    <svg class="lr-icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                        <path d="M2 12h4l3-9 5 18 3-9h5"/>
                    </svg>
                    <span>~24 kbps Mono &bull; Video Off</span>
                </span>
            </div>

            <h1 class="lr-title"><c:out value="${room.title}" /></h1>

            <div class="lr-meta-badges">
                <span class="lr-meta-badge">
                    <svg class="lr-icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                        <path d="M12 2a3 3 0 0 0-3 3v7a3 3 0 0 0 6 0V5a3 3 0 0 0-3-3Z"/>
                        <path d="M19 10v2a7 7 0 0 1-14 0v-2"/>
                    </svg>
                    <span>Member Mics: <strong><c:out value="${room.allowMemberMics ? 'Allowed' : 'Restricted'}" /></strong></span>
                </span>

                <c:if test="${not empty room.bookTitle}">
                    <span class="lr-meta-badge">
                        <svg class="lr-icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                            <path d="M4 19.5v-15A2.5 2.5 0 0 1 6.5 2H20v20H6.5a2.5 2.5 0 0 1 0-5H20"/>
                        </svg>
                        <span>Book: <strong><c:out value="${room.bookTitle}" /></strong></span>
                    </span>
                </c:if>
            </div>

            <div id="raisedHandsBanner" class="lr-hands-banner" style="display:none;" aria-live="polite">
                <div class="lr-hands-header">
                    <span>✋ Hands Raised to Speak (<span id="raisedHandsCount">0</span>)</span>
                </div>
                <div id="raisedHandsChips" class="lr-hands-chips"></div>
            </div>

            <c:if test="${sessionScope.userRole eq 'ADMIN'}">
                <div class="lr-admin-bar">
                    <c:choose>
                        <c:when test="${room.status ne 'LIVE'}">
                            <form action="${pageContext.request.contextPath}/live-room" method="post" class="inline-form">
                                <input type="hidden" name="action" value="startRoom" />
                                <button type="submit" class="btn btn-gold btn-sm">
                                    <svg class="lr-icon" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                                        <polygon points="6 4 20 12 6 20 6 4"/>
                                    </svg>
                                    <span>Start Live Room</span>
                                </button>
                            </form>
                        </c:when>
                        <c:otherwise>
                            <form action="${pageContext.request.contextPath}/live-room" method="post" class="inline-form">
                                <input type="hidden" name="action" value="stopRoom" />
                                <button type="submit" class="btn btn-outline-navy btn-sm">
                                    <svg class="lr-icon" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                                        <rect x="5" y="5" width="14" height="14" rx="2"/>
                                    </svg>
                                    <span>End Session</span>
                                </button>
                            </form>
                        </c:otherwise>
                    </c:choose>

                    <form action="${pageContext.request.contextPath}/live-room" method="post" class="inline-form">
                        <input type="hidden" name="action" value="toggleAllMics" />
                        <button type="submit" class="btn btn-navy btn-sm">
                            <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                                <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/>
                                <line x1="17" y1="11" x2="23" y2="11"/>
                            </svg>
                            <span><c:out value="${room.allowMemberMics ? 'Disable Member Mics' : 'Allow Member Mics'}" /></span>
                        </button>
                    </form>
                </div>
            </c:if>

            <!-- Member Live Controls -->
            <div class="lr-controls-grid">
                <c:choose>
                    <c:when test="${empty currentParticipant}">
                        <form action="${pageContext.request.contextPath}/live-room" method="post" class="inline-form" style="width:100%;">
                            <input type="hidden" name="action" value="joinRoom" />
                            <button type="submit" class="btn btn-gold btn-sm">
                                <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                                    <path d="M15 3h4a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2h-4"/>
                                    <polyline points="10 17 15 12 10 7"/><line x1="15" y1="12" x2="3" y2="12"/>
                                </svg>
                                <span>Join Audio Room</span>
                            </button>
                        </form>
                    </c:when>
                    <c:otherwise>
                        <c:set var="canUnmute" value="${sessionScope.userRole eq 'ADMIN' or (room.allowMemberMics and currentParticipant.canSpeak)}" />

                        <button type="button"
                                id="liveMicBtn"
                                class="btn ${currentParticipant.isMuted ? 'btn-navy' : 'btn-gold'} btn-sm"
                                ${!canUnmute ? 'disabled' : ''}>
                            <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                                <path d="M12 2a3 3 0 0 0-3 3v7a3 3 0 0 0 6 0V5a3 3 0 0 0-3-3Z"/>
                                <path d="M19 10v2a7 7 0 0 1-14 0v-2"/><line x1="12" y1="19" x2="12" y2="22"/>
                            </svg>
                            <span id="liveMicLabel"><c:out value="${currentParticipant.isMuted ? 'Turn Mic ON' : 'Turn Mic OFF (Live)'}" /></span>
                        </button>

                        <button type="button"
                                id="pttBtn"
                                class="btn btn-outline-navy btn-sm"
                                ${!canUnmute ? 'disabled' : ''}>
                            <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                                <circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="3"/>
                            </svg>
                            <span>Hold to Talk</span>
                        </button>

                        <button type="button"
                                id="raiseHandBtn"
                                class="btn ${currentParticipant.handRaised ? 'btn-gold is-raised' : 'btn-outline-navy'} btn-sm"
                                aria-pressed="${currentParticipant.handRaised}">
                            <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                                <path d="M18 11V6a2 2 0 0 0-2-2v0a2 2 0 0 0-2 2v0"/>
                                <path d="M14 10V4a2 2 0 0 0-2-2v0a2 2 0 0 0-2 2v2"/>
                                <path d="M10 10.5V6a2 2 0 0 0-2-2v0a2 2 0 0 0-2 2v8"/>
                                <path d="M18 8a2 2 0 1 1 4 0v6a8 8 0 0 1-8 8h-2c-2.8 0-4.5-.86-5.99-2.34l-3.6-3.6a2 2 0 0 1 2.83-2.82L7 15"/>
                            </svg>
                            <span id="raiseHandLabel"><c:out value="${currentParticipant.handRaised ? 'Lower Hand' : 'Raise Hand'}" /></span>
                        </button>

                        <form action="${pageContext.request.contextPath}/live-room" method="post" class="inline-form">
                            <input type="hidden" name="action" value="leaveRoom" />
                            <button type="submit" class="btn btn-outline-navy btn-sm">
                                <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                                    <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>
                                    <polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/>
                                </svg>
                                <span>Leave Room</span>
                            </button>
                        </form>
                    </c:otherwise>
                </c:choose>
            </div>

            <div class="lr-status-bar">
                <div class="lr-status-left">
                    <span class="lr-eq-bars" id="audioEqBars" aria-hidden="true">
                        <span></span><span></span><span></span><span></span>
                    </span>
                    <p id="audioDataStatus" style="margin:0;">
                        Connecting to /ws/live-room for real-time audio &amp; chat...
                    </p>
                </div>
            </div>
        </section>

        <section class="lr-grid">
            <!-- Left: Low-Bandwidth Text, Swipe-to-Reply & Session Media Chat -->
            <div class="lr-card">
                <div class="lr-card-header">
                    <h2 class="lr-card-title">
                        <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                            <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>
                        </svg>
                        <span>Club Chat &amp; Session Media</span>
                    </h2>
                    <span class="lr-data-chip">Swipe to Reply &bull; Temp Files</span>
                </div>
                <p class="author-text" style="margin-top:0.2rem;">
                    Swipe left or right on any message to reply. Shared images, PDFs &amp; media are downloadable and auto-deleted when the session ends.
                </p>

                <div class="lr-chat-feed">
                    <ul id="chatMessagesList" class="lr-chat-list">
                        <c:forEach var="msg" items="${messages}">
                            <li class="lr-chat-item" data-sender-name="<c:out value='${msg.senderName}' />" data-msg-text="<c:out value='${msg.messageText}' />">
                                <div class="lr-chat-meta">
                                    <div class="lr-chat-meta-left">
                                        <strong><c:out value="${msg.senderName}" /></strong>
                                        <span class="pill-tag"><c:out value="${msg.senderRole}" /></span>
                                        <c:if test="${not empty msg.pinnedPage}">
                                            <span class="lr-page-chip">
                                                <svg class="lr-icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                                                    <path d="M4 19.5v-15A2.5 2.5 0 0 1 6.5 2H20v20H6.5a2.5 2.5 0 0 1 0-5H20"/>
                                                </svg>
                                                <span>Page <c:out value="${msg.pinnedPage}" /></span>
                                            </span>
                                        </c:if>
                                    </div>
                                    <button type="button" class="lr-reply-trigger" aria-label="Reply to ${msg.senderName}">&#8617; Reply</button>
                                </div>

                                <c:if test="${not empty msg.replyToText}">
                                    <div class="lr-quoted-box">
                                        <span class="lr-quoted-sender">&#8617; <c:out value="${msg.replyToSender}" /></span>
                                        <span><c:out value="${msg.replyToText}" /></span>
                                    </div>
                                </c:if>

                                <div class="lr-chat-body">
                                    <c:out value="${msg.messageText}" />
                                </div>

                                <c:if test="${not empty msg.attachmentId}">
                                    <div class="lr-attachment-box">
                                        <c:if test="${msg.attachmentKind eq 'image'}">
                                            <img src="${pageContext.request.contextPath}/live-room/media?id=${msg.attachmentId}"
                                                 alt="<c:out value='${msg.attachmentName}' />"
                                                 class="lr-attachment-img"
                                                 loading="lazy" />
                                        </c:if>
                                        <c:if test="${msg.attachmentKind eq 'audio'}">
                                            <audio controls preload="metadata" style="width:100%; margin-bottom:0.4rem;"
                                                   src="${pageContext.request.contextPath}/live-room/media?id=${msg.attachmentId}"></audio>
                                        </c:if>
                                        <c:if test="${msg.attachmentKind eq 'video'}">
                                            <video controls preload="metadata" style="width:100%; max-height:220px; border-radius:8px; margin-bottom:0.4rem;"
                                                   src="${pageContext.request.contextPath}/live-room/media?id=${msg.attachmentId}"></video>
                                        </c:if>
                                        <div class="lr-attachment-footer">
                                            <div>
                                                <c:if test="${msg.attachmentKind eq 'pdf'}">
                                                    <span class="lr-attachment-pdf-badge">PDF</span>
                                                </c:if>
                                                <strong><c:out value="${msg.attachmentName}" /></strong>
                                            </div>
                                            <a class="lr-download-link"
                                               href="${pageContext.request.contextPath}/live-room/media?id=${msg.attachmentId}&amp;download=1"
                                               download="<c:out value='${msg.attachmentName}' />">
                                                &#8681; Download
                                            </a>
                                        </div>
                                    </div>
                                </c:if>
                            </li>
                        </c:forEach>
                    </ul>
                    <p id="emptyChatNote" class="muted-note" style="${empty messages ? '' : 'display:none;'}">
                        No messages yet. Start the discussion below.
                    </p>
                </div>

                <!-- Active Reply Target Indicator -->
                <div id="replyComposerBanner" class="lr-reply-banner" role="status">
                    <div id="replyComposerText" class="lr-reply-banner-text"></div>
                    <button type="button" id="cancelReplyBtn" class="lr-reply-cancel" aria-label="Cancel reply">&times;</button>
                </div>

                <form id="liveChatForm"
                      action="${pageContext.request.contextPath}/live-room"
                      method="post"
                      enctype="multipart/form-data"
                      class="lr-chat-form">
                    <input type="hidden" name="action" value="sendChat" />
                    <input type="hidden" id="replyToSenderInput" name="replyToSender" value="" />
                    <input type="hidden" id="replyToTextInput" name="replyToText" value="" />

                    <div class="lr-chat-inputs">
                        <input type="text" id="chatMessageInput" name="messageText" placeholder="Type a note or question..." maxlength="500" />
                        <input type="number" id="chatPinnedPageInput" name="pinnedPage" placeholder="Pg #" min="1" aria-label="Pinned book page number" />
                    </div>
                    <button type="submit" class="btn btn-gold btn-sm">
                        <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                            <line x1="22" y1="2" x2="11" y2="13"/><polygon points="22 2 15 22 11 13 2 9 22 2"/>
                        </svg>
                        <span>Send</span>
                    </button>

                    <div class="lr-media-row">
                        <label class="lr-file-label">
                            <span>&#128206; Attach Image / PDF / Media</span>
                            <input type="file" id="chatMediaInput" name="mediaFile" accept="image/*,application/pdf,audio/*,video/*,.doc,.docx,.txt,.ppt,.pptx" style="display:none;" />
                        </label>
                        <span id="selectedMediaLabel">Temp file (deleted on session end, max 15 MB)</span>
                    </div>
                </form>
            </div>

            <!-- Right: Participants & Admin Mic Controls -->
            <aside class="lr-card">
                <div class="lr-card-header">
                    <h2 class="lr-card-title">
                        <svg class="lr-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                            <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/>
                            <path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/>
                        </svg>
                        <span>Participants</span>
                    </h2>
                    <span class="lr-count-badge" id="participantCount"><c:out value="${participants.length}" /></span>
                </div>

                <c:choose>
                    <c:when test="${not empty participants}">
                        <ul class="lr-peer-list">
                            <c:forEach var="p" items="${participants}">
                                <li class="lr-peer-item ${p.handRaised ? 'is-hand-raised' : ''}"
                                    data-participant-row="${p.userId}"
                                    data-participant-name="<c:out value='${p.fullName}' />">
                                    <div class="lr-peer-left">
                                        <span class="lr-avatar" aria-hidden="true">
                                            <c:out value="${p.fullName.substring(0, 1).toUpperCase()}" />
                                        </span>
                                        <div class="lr-peer-text">
                                            <div class="lr-peer-name-row">
                                                <span class="fav-title"><c:out value="${p.fullName}" /></span>
                                                <span class="lr-raised-badge">✋ HAND RAISED</span>
                                            </div>
                                            <span class="fav-sub" data-participant-user="${p.userId}">
                                                <c:out value="${p.role}" />
                                                <c:if test="${p.handRaised}"> &bull; ✋ Hand Raised</c:if>
                                                <c:if test="${p.isMuted}"> &bull; 🔇 Muted</c:if>
                                                <c:if test="${!p.isMuted}"> &bull; 🎙️ Mic On</c:if>
                                            </span>
                                        </div>
                                    </div>

                                    <c:if test="${sessionScope.userRole eq 'ADMIN' and p.userId ne sessionScope.userId}">
                                        <form action="${pageContext.request.contextPath}/live-room" method="post" class="inline-form">
                                            <input type="hidden" name="action" value="setSpeakerPermission" />
                                            <input type="hidden" name="targetUserId" value="${p.userId}" />
                                            <input type="hidden" name="canSpeak" value="${!p.canSpeak}" />
                                            <button type="submit" class="btn btn-outline-navy btn-sm" style="border-radius:10px; min-height:36px;">
                                                <c:out value="${p.canSpeak ? 'Mute' : 'Allow Mic'}" />
                                            </button>
                                        </form>
                                    </c:if>
                                </li>
                            </c:forEach>
                        </ul>
                    </c:when>
                    <c:otherwise>
                        <p class="muted-note" style="margin-top:0.75rem;">No one is currently in the room.</p>
                    </c:otherwise>
                </c:choose>
            </aside>
        </section>
    </main>

    <div id="remoteAudioContainer" style="position:fixed; left:-9999px; width:1px; height:1px; overflow:hidden;" aria-hidden="true"></div>

    <script>
        (function () {
            const statusEl = document.getElementById("audioDataStatus");
            const eqBarsEl = document.getElementById("audioEqBars");
            const pttBtn = document.getElementById("pttBtn");
            const liveMicBtn = document.getElementById("liveMicBtn");
            const liveMicLabel = document.getElementById("liveMicLabel");
            const raiseHandBtn = document.getElementById("raiseHandBtn");
            const raiseHandLabel = document.getElementById("raiseHandLabel");
            const raisedHandsBanner = document.getElementById("raisedHandsBanner");
            const raisedHandsCountEl = document.getElementById("raisedHandsCount");
            const raisedHandsChipsEl = document.getElementById("raisedHandsChips");
            const remoteAudioContainer = document.getElementById("remoteAudioContainer");

            const chatForm = document.getElementById("liveChatForm");
            const chatInput = document.getElementById("chatMessageInput");
            const pinnedPageInput = document.getElementById("chatPinnedPageInput");
            const mediaInput = document.getElementById("chatMediaInput");
            const selectedMediaLabel = document.getElementById("selectedMediaLabel");
            const chatListEl = document.getElementById("chatMessagesList");
            const emptyChatNoteEl = document.getElementById("emptyChatNote");

            const replyBannerEl = document.getElementById("replyComposerBanner");
            const replyBannerTextEl = document.getElementById("replyComposerText");
            const cancelReplyBtn = document.getElementById("cancelReplyBtn");
            const replyToSenderInput = document.getElementById("replyToSenderInput");
            const replyToTextInput = document.getElementById("replyToTextInput");

            const topToastEl = document.getElementById("topChatToast");
            const topToastTitleEl = document.getElementById("topChatToastTitle");
            const topToastPreviewEl = document.getElementById("topChatToastPreview");
            const topToastCloseBtn = document.getElementById("topChatToastClose");

            const contextPath = "${pageContext.request.contextPath}";
            const currentUserId = ${empty sessionScope.userId ? 0 : sessionScope.userId};
            const currentUserName = "<c:out value='${sessionScope.userName}' />";
            const currentUserRole = "<c:out value='${sessionScope.userRole}' />";
            const roomUrl = contextPath + "/live-room";
            const isInRoom = ${not empty currentParticipant};
            const initialMuted = ${empty currentParticipant or currentParticipant.isMuted};
            const initialHandRaised = ${not empty currentParticipant and currentParticipant.handRaised};
            const canUnmute = ${empty currentParticipant ? false : (sessionScope.userRole eq 'ADMIN' or (room.allowMemberMics and currentParticipant.canSpeak))};

            const protocol = window.location.protocol === "https:" ? "wss:" : "ws:";
            const wsUrl = protocol + "//" + window.location.host + contextPath + "/ws/live-room";

            const rtcConfig = {
                iceServers: [
                    { urls: "stun:stun.l.google.com:19302" },
                    { urls: "stun:stun1.l.google.com:19302" }
                ]
            };

            let ws = null;
            let selfPeerId = null;
            let localStream = null;
            let micUnmuted = isInRoom && canUnmute && !initialMuted;
            let handRaised = isInRoom && initialHandRaised;
            let reconnectTimer = null;
            let syncTimer = null;
            let toastTimer = null;
            const peerConnections = new Map();
            const pendingIceByPeer = new Map();

            function showUpperNotification(title, previewText) {
                if (!topToastEl || !topToastTitleEl || !topToastPreviewEl) {
                    return;
                }
                topToastTitleEl.textContent = title;
                topToastPreviewEl.textContent = previewText;
                topToastEl.classList.add("is-visible");
                clearTimeout(toastTimer);
                toastTimer = setTimeout(() => {
                    topToastEl.classList.remove("is-visible");
                }, 4200);
            }

            if (topToastCloseBtn && topToastEl) {
                topToastCloseBtn.addEventListener("click", () => {
                    clearTimeout(toastTimer);
                    topToastEl.classList.remove("is-visible");
                });
            }

            function setReplyTarget(senderName, text) {
                if (!replyToSenderInput || !replyToTextInput || !replyBannerEl || !replyBannerTextEl) {
                    return;
                }
                const cleanSender = senderName || "Member";
                const cleanText = (text || "").trim().slice(0, 180) || "(Shared media)";
                replyToSenderInput.value = cleanSender;
                replyToTextInput.value = cleanText;
                replyBannerTextEl.textContent = "Replying to " + cleanSender + ": " + cleanText;
                replyBannerEl.classList.add("is-active");
                if (chatInput) {
                    chatInput.focus();
                }
            }

            function clearReplyTarget() {
                if (replyToSenderInput) replyToSenderInput.value = "";
                if (replyToTextInput) replyToTextInput.value = "";
                if (replyBannerEl) replyBannerEl.classList.remove("is-active");
                if (replyBannerTextEl) replyBannerTextEl.textContent = "";
            }

            if (cancelReplyBtn) {
                cancelReplyBtn.addEventListener("click", clearReplyTarget);
            }

            function attachSwipeAndReplyHandlers(li) {
                if (!li) return;
                const senderName = li.getAttribute("data-sender-name") || "Member";
                const msgText = li.getAttribute("data-msg-text") || "";

                const replyBtn = li.querySelector(".lr-reply-trigger");
                if (replyBtn) {
                    replyBtn.addEventListener("click", (ev) => {
                        ev.stopPropagation();
                        setReplyTarget(senderName, msgText);
                    });
                }

                let startX = null;
                let startY = null;

                li.addEventListener("pointerdown", (ev) => {
                    if (ev.target.closest("a, button, audio, video, img")) return;
                    startX = ev.clientX;
                    startY = ev.clientY;
                });

                li.addEventListener("pointermove", (ev) => {
                    if (startX === null || startY === null) return;
                    const dx = ev.clientX - startX;
                    const dy = ev.clientY - startY;
                    if (Math.abs(dx) > 12 && Math.abs(dx) > Math.abs(dy) * 1.4) {
                        const clamped = Math.max(-64, Math.min(64, dx));
                        li.style.transform = "translateX(" + clamped + "px)";
                        li.classList.toggle("is-swipe-ready", Math.abs(clamped) >= 42);
                    }
                });

                const finishSwipe = (ev) => {
                    if (startX === null) return;
                    const dx = ev.clientX - startX;
                    startX = null;
                    startY = null;
                    li.style.transform = "";
                    li.classList.remove("is-swipe-ready");
                    if (Math.abs(dx) >= 48) {
                        setReplyTarget(senderName, msgText);
                    }
                };

                li.addEventListener("pointerup", finishSwipe);
                li.addEventListener("pointercancel", () => {
                    startX = null;
                    startY = null;
                    li.style.transform = "";
                    li.classList.remove("is-swipe-ready");
                });
            }

            document.querySelectorAll("#chatMessagesList li.lr-chat-item").forEach(attachSwipeAndReplyHandlers);

            if (mediaInput && selectedMediaLabel) {
                mediaInput.addEventListener("change", () => {
                    const file = mediaInput.files && mediaInput.files[0];
                    if (!file) {
                        selectedMediaLabel.textContent = "Temp file (deleted on session end, max 15 MB)";
                        return;
                    }
                    const kb = Math.max(1, Math.round(file.size / 1024));
                    selectedMediaLabel.textContent = file.name + " (" + kb + " KB • temp)";
                });
            }

            function setStatus(msg) {
                if (statusEl) {
                    statusEl.textContent = msg;
                }
            }

            function syncEqualizer(active) {
                if (eqBarsEl) {
                    eqBarsEl.classList.toggle("is-active", Boolean(active));
                }
            }

            function unlockRemoteAudioPlayback() {
                if (!remoteAudioContainer) {
                    return;
                }
                const audioEls = remoteAudioContainer.querySelectorAll("audio");
                audioEls.forEach((el) => {
                    el.muted = false;
                    el.volume = 1.0;
                    if (el.srcObject) {
                        el.play().catch(() => {});
                    }
                });
            }

            document.addEventListener("pointerdown", unlockRemoteAudioPlayback, { passive: true });
            document.addEventListener("click", unlockRemoteAudioPlayback, { passive: true });

            function updateMicButtonUI() {
                if (!liveMicBtn) {
                    return;
                }
                if (micUnmuted) {
                    liveMicBtn.classList.remove("btn-navy");
                    liveMicBtn.classList.add("btn-gold", "is-hot");
                    if (liveMicLabel) {
                        liveMicLabel.textContent = "Turn Mic OFF (Live)";
                    }
                } else {
                    liveMicBtn.classList.remove("btn-gold", "is-hot");
                    liveMicBtn.classList.add("btn-navy");
                    if (liveMicLabel) {
                        liveMicLabel.textContent = "Turn Mic ON";
                    }
                }
                syncEqualizer(micUnmuted || peerConnections.size > 0);
            }

            function updateRaiseHandButtonUI() {
                if (!raiseHandBtn) {
                    return;
                }
                if (handRaised) {
                    raiseHandBtn.classList.remove("btn-outline-navy");
                    raiseHandBtn.classList.add("btn-gold", "is-raised");
                    raiseHandBtn.setAttribute("aria-pressed", "true");
                    if (raiseHandLabel) {
                        raiseHandLabel.textContent = "Lower Hand";
                    }
                } else {
                    raiseHandBtn.classList.remove("btn-gold", "is-raised");
                    raiseHandBtn.classList.add("btn-outline-navy");
                    raiseHandBtn.setAttribute("aria-pressed", "false");
                    if (raiseHandLabel) {
                        raiseHandLabel.textContent = "Raise Hand";
                    }
                }
            }

            function refreshRaisedHandsStripAndOrder() {
                const listEl = document.querySelector("ul.lr-peer-list");
                if (!listEl) {
                    return;
                }
                const rows = Array.from(listEl.querySelectorAll("li.lr-peer-item"));
                const raisedNames = [];

                rows.forEach((row) => {
                    if (row.classList.contains("is-hand-raised")) {
                        raisedNames.push(row.getAttribute("data-participant-name") || "Member");
                    }
                });

                rows.sort((a, b) => {
                    const aRaised = a.classList.contains("is-hand-raised") ? 0 : 1;
                    const bRaised = b.classList.contains("is-hand-raised") ? 0 : 1;
                    return aRaised - bRaised;
                });
                rows.forEach((row) => listEl.appendChild(row));

                if (raisedHandsBanner && raisedHandsChipsEl && raisedHandsCountEl) {
                    if (raisedNames.length === 0) {
                        raisedHandsBanner.style.display = "none";
                        raisedHandsChipsEl.innerHTML = "";
                        raisedHandsCountEl.textContent = "0";
                    } else {
                        raisedHandsBanner.style.display = "";
                        raisedHandsCountEl.textContent = String(raisedNames.length);
                        raisedHandsChipsEl.innerHTML = "";
                        raisedNames.forEach((name) => {
                            const chip = document.createElement("span");
                            chip.className = "lr-hand-chip";
                            chip.textContent = "✋ " + name;
                            raisedHandsChipsEl.appendChild(chip);
                        });
                    }
                }
            }

            function updateParticipantStatusBadge(userId, muted) {
                if (!userId) return;
                const badge = document.querySelector('[data-participant-user="' + userId + '"]');
                if (!badge) return;
                const baseText = badge.textContent.replace(/\s*•\s*(🔇 Muted|🎙️ Mic On)/g, "");
                badge.textContent = baseText + (muted ? " • 🔇 Muted" : " • 🎙️ Mic On");
            }

            function updateParticipantHandBadge(userId, raised, fallbackName) {
                if (!userId) return;
                const row = document.querySelector('[data-participant-row="' + userId + '"]');
                if (row) {
                    if (fallbackName && !row.getAttribute("data-participant-name")) {
                        row.setAttribute("data-participant-name", fallbackName);
                    }
                    row.classList.toggle("is-hand-raised", Boolean(raised));
                }
                const badge = document.querySelector('[data-participant-user="' + userId + '"]');
                if (badge) {
                    const cleanText = badge.textContent.replace(/\s*•\s*✋ Hand Raised/g, "");
                    if (raised) {
                        const micMatch = cleanText.match(/(\s*•\s*(?:🔇 Muted|🎙️ Mic On))/);
                        badge.textContent = micMatch
                            ? cleanText.replace(micMatch[1], " • ✋ Hand Raised" + micMatch[1])
                            : cleanText + " • ✋ Hand Raised";
                    } else {
                        badge.textContent = cleanText;
                    }
                }
                refreshRaisedHandsStripAndOrder();
            }

            async function toggleHandWithoutReload() {
                if (!isInRoom) return;
                handRaised = !handRaised;
                updateRaiseHandButtonUI();
                updateParticipantHandBadge(currentUserId, handRaised, currentUserName);

                if (ws && ws.readyState === WebSocket.OPEN) {
                    ws.send(JSON.stringify({
                        type: "hand-state",
                        userId: currentUserId,
                        handRaised: handRaised
                    }));
                }
                setStatus(handRaised ? "✋ Your hand is raised — everyone in the room can see it." : "Hand lowered.");

                const body = new URLSearchParams();
                body.set("action", "toggleRaiseHand");
                try {
                    await fetch(roomUrl, {
                        method: "POST",
                        headers: {
                            "Content-Type": "application/x-www-form-urlencoded",
                            "X-Requested-With": "fetch"
                        },
                        body: body.toString(),
                        credentials: "same-origin"
                    });
                } catch (e) {}
            }

            function resetRoomUiForNewSession() {
                if (chatListEl) chatListEl.innerHTML = "";
                if (emptyChatNoteEl) emptyChatNoteEl.style.display = "";
                clearReplyTarget();
                const participantCountEl = document.getElementById("participantCount");
                if (participantCountEl) participantCountEl.textContent = "0";
                const participantListEl = document.querySelector("ul.lr-peer-list");
                if (participantListEl) participantListEl.innerHTML = "";
                peerConnections.forEach((_, remotePeerId) => cleanupPeer(remotePeerId));
                if (localStream) {
                    localStream.getAudioTracks().forEach((track) => {
                        track.enabled = false;
                    });
                }
                micUnmuted = false;
                handRaised = false;
                updateMicButtonUI();
                updateRaiseHandButtonUI();
                refreshRaisedHandsStripAndOrder();
                syncEqualizer(false);
                showUpperNotification("Session Ended", "Chat history and temporary media were cleared.");
                setStatus("Session ended — chat, temporary media, and participants reset.");
            }

            function appendChatMessageInstant(payload, notifyIncoming) {
                const senderName = payload.senderName || "Member";
                const senderRole = payload.senderRole || "MEMBER";
                const text = payload.text || "";
                const pinnedPage = payload.pinnedPage;
                const replyToSender = payload.replyToSender;
                const replyToText = payload.replyToText;
                const attachment = payload.attachment;

                if (!chatListEl || (!text && !attachment)) {
                    return;
                }
                if (emptyChatNoteEl) {
                    emptyChatNoteEl.style.display = "none";
                }

                const li = document.createElement("li");
                li.className = "lr-chat-item";
                li.setAttribute("data-sender-name", senderName);
                li.setAttribute("data-msg-text", text || (attachment ? attachment.name : ""));

                const metaDiv = document.createElement("div");
                metaDiv.className = "lr-chat-meta";

                const metaLeft = document.createElement("div");
                metaLeft.className = "lr-chat-meta-left";

                const nameStrong = document.createElement("strong");
                nameStrong.textContent = senderName;
                metaLeft.appendChild(nameStrong);

                const roleSpan = document.createElement("span");
                roleSpan.className = "pill-tag";
                roleSpan.textContent = senderRole;
                metaLeft.appendChild(roleSpan);

                if (pinnedPage && Number(pinnedPage) > 0) {
                    const pageSpan = document.createElement("span");
                    pageSpan.className = "lr-page-chip";
                    pageSpan.textContent = "Page " + Number(pinnedPage);
                    metaLeft.appendChild(pageSpan);
                }

                const replyBtn = document.createElement("button");
                replyBtn.type = "button";
                replyBtn.className = "lr-reply-trigger";
                replyBtn.innerHTML = "&#8617; Reply";

                metaDiv.appendChild(metaLeft);
                metaDiv.appendChild(replyBtn);
                li.appendChild(metaDiv);

                if (replyToText) {
                    const quoteBox = document.createElement("div");
                    quoteBox.className = "lr-quoted-box";
                    const qSender = document.createElement("span");
                    qSender.className = "lr-quoted-sender";
                    qSender.textContent = "↩ " + (replyToSender || "Member");
                    const qBody = document.createElement("span");
                    qBody.textContent = replyToText;
                    quoteBox.appendChild(qSender);
                    quoteBox.appendChild(qBody);
                    li.appendChild(quoteBox);
                }

                if (text) {
                    const bodyDiv = document.createElement("div");
                    bodyDiv.className = "lr-chat-body";
                    bodyDiv.textContent = text;
                    li.appendChild(bodyDiv);
                }

                if (attachment && attachment.id) {
                    const mediaUrl = contextPath + "/live-room/media?id=" + encodeURIComponent(attachment.id);
                    const downloadUrl = mediaUrl + "&download=1";
                    const attBox = document.createElement("div");
                    attBox.className = "lr-attachment-box";

                    if (attachment.kind === "image") {
                        const img = document.createElement("img");
                        img.src = mediaUrl;
                        img.alt = attachment.name || "Shared image";
                        img.className = "lr-attachment-img";
                        img.loading = "lazy";
                        attBox.appendChild(img);
                    } else if (attachment.kind === "audio") {
                        const aud = document.createElement("audio");
                        aud.src = mediaUrl;
                        aud.controls = true;
                        aud.preload = "metadata";
                        aud.style.width = "100%";
                        aud.style.marginBottom = "0.4rem";
                        attBox.appendChild(aud);
                    } else if (attachment.kind === "video") {
                        const vid = document.createElement("video");
                        vid.src = mediaUrl;
                        vid.controls = true;
                        vid.preload = "metadata";
                        vid.style.width = "100%";
                        vid.style.maxHeight = "220px";
                        vid.style.borderRadius = "8px";
                        vid.style.marginBottom = "0.4rem";
                        attBox.appendChild(vid);
                    }

                    const footer = document.createElement("div");
                    footer.className = "lr-attachment-footer";

                    const leftInfo = document.createElement("div");
                    if (attachment.kind === "pdf") {
                        const pdfBadge = document.createElement("span");
                        pdfBadge.className = "lr-attachment-pdf-badge";
                        pdfBadge.textContent = "PDF";
                        leftInfo.appendChild(pdfBadge);
                    }
                    const fileStrong = document.createElement("strong");
                    fileStrong.textContent = attachment.name || "Session Media";
                    leftInfo.appendChild(fileStrong);

                    const dlLink = document.createElement("a");
                    dlLink.className = "lr-download-link";
                    dlLink.href = downloadUrl;
                    dlLink.setAttribute("download", attachment.name || "download");
                    dlLink.innerHTML = "&#8681; Download";

                    footer.appendChild(leftInfo);
                    footer.appendChild(dlLink);
                    attBox.appendChild(footer);
                    li.appendChild(attBox);
                }

                attachSwipeAndReplyHandlers(li);
                chatListEl.appendChild(li);
                if (chatListEl.parentElement) {
                    chatListEl.parentElement.scrollTop = chatListEl.parentElement.scrollHeight;
                }

                if (notifyIncoming) {
                    const pageSuffix = (pinnedPage && Number(pinnedPage) > 0) ? " • Pg " + Number(pinnedPage) : "";
                    const preview = text || (attachment ? "Shared " + attachment.name : "New message");
                    showUpperNotification("💬 " + senderName + pageSuffix, preview);
                }
            }

            async function ensureLocalAudio() {
                if (localStream) {
                    return localStream;
                }
                if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
                    setStatus("Mic unavailable: open over HTTPS on mobile browsers (iOS/Android).");
                    return null;
                }
                try {
                    localStream = await navigator.mediaDevices.getUserMedia({
                        audio: {
                            echoCancellation: true,
                            noiseSuppression: true,
                            autoGainControl: true,
                            channelCount: 1
                        },
                        video: false
                    });
                } catch (err) {
                    localStream = await navigator.mediaDevices.getUserMedia({
                        audio: true,
                        video: false
                    });
                }

                localStream.getAudioTracks().forEach((track) => {
                    track.enabled = micUnmuted;
                });

                for (const [remotePeerId, pc] of peerConnections.entries()) {
                    const audioTransceiver = pc.getTransceivers().find(
                        (t) => t.receiver && t.receiver.track && t.receiver.track.kind === "audio"
                    );
                    const hasAudioSender = pc.getSenders().some((s) => s.track && s.track.kind === "audio");
                    if (!hasAudioSender) {
                        localStream.getAudioTracks().forEach((track) => {
                            if (audioTransceiver && typeof audioTransceiver.replaceTrack === "function") {
                                audioTransceiver.direction = "sendrecv";
                                audioTransceiver.replaceTrack(track).catch(() => pc.addTrack(track, localStream));
                            } else {
                                pc.addTrack(track, localStream);
                            }
                        });
                        if (pc.signalingState === "stable") {
                            await createAndSendOffer(remotePeerId, pc);
                        }
                    }
                }
                return localStream;
            }

            function limitOpusBitrate(sdp, maxBitrateKbps) {
                if (!sdp || !sdp.includes("a=rtpmap:")) {
                    return sdp;
                }
                const lines = sdp.split("\r\n");
                let opusPayloadType = null;
                for (const line of lines) {
                    const match = line.match(/^a=rtpmap:(\d+)\s+opus\/48000/i);
                    if (match) {
                        opusPayloadType = match[1];
                        break;
                    }
                }
                if (!opusPayloadType) {
                    return sdp;
                }
                const fmtpPrefix = "a=fmtp:" + opusPayloadType + " ";
                const bps = maxBitrateKbps * 1000;
                let updated = false;
                const out = lines.map((line) => {
                    if (line.startsWith(fmtpPrefix)) {
                        updated = true;
                        return line.includes("maxaveragebitrate=")
                            ? line.replace(/maxaveragebitrate=\d+/, "maxaveragebitrate=" + bps)
                            : line + ";maxaveragebitrate=" + bps + ";usedtx=1";
                    }
                    return line;
                });
                if (!updated) {
                    const idx = out.findIndex((l) => l.startsWith("a=rtpmap:" + opusPayloadType + " "));
                    if (idx >= 0) {
                        out.splice(idx + 1, 0, fmtpPrefix + "maxaveragebitrate=" + bps + ";usedtx=1");
                    }
                }
                return out.join("\r\n");
            }

            async function createAndSendOffer(remotePeerId, pc) {
                if (!ws || ws.readyState !== WebSocket.OPEN) {
                    return;
                }
                const offer = await pc.createOffer({ offerToReceiveAudio: true, offerToReceiveVideo: false });
                offer.sdp = limitOpusBitrate(offer.sdp, 24);
                await pc.setLocalDescription(offer);
                ws.send(JSON.stringify({
                    type: "offer",
                    targetPeerId: remotePeerId,
                    sdp: pc.localDescription
                }));
            }

            async function persistMuteState(muted) {
                if (!isInRoom) {
                    return;
                }
                const body = new URLSearchParams();
                body.set("action", "toggleSelfMute");
                try {
                    await fetch(roomUrl, {
                        method: "POST",
                        headers: { "Content-Type": "application/x-www-form-urlencoded" },
                        body: body.toString(),
                        credentials: "same-origin"
                    });
                } catch (e) {}
            }

            async function setMicActive(active, syncDb) {
                unlockRemoteAudioPlayback();
                if (!isInRoom || !canUnmute) {
                    setStatus("Join the room and ensure your mic is allowed before speaking.");
                    return;
                }
                const nextUnmuted = Boolean(active);
                if (nextUnmuted) {
                    try {
                        const stream = await ensureLocalAudio();
                        if (!stream) {
                            micUnmuted = false;
                            updateMicButtonUI();
                            return;
                        }
                    } catch (err) {
                        micUnmuted = false;
                        updateMicButtonUI();
                        setStatus("Microphone permission denied or blocked on this device.");
                        return;
                    }
                }
                micUnmuted = nextUnmuted;
                updateMicButtonUI();

                if (localStream) {
                    localStream.getAudioTracks().forEach((track) => {
                        track.enabled = micUnmuted;
                    });
                }
                updateParticipantStatusBadge(currentUserId, !micUnmuted);

                if (ws && ws.readyState === WebSocket.OPEN) {
                    ws.send(JSON.stringify({
                        type: "mute-state",
                        userId: currentUserId,
                        muted: !micUnmuted
                    }));
                }
                if (syncDb) {
                    persistMuteState(!micUnmuted);
                }
                setStatus(micUnmuted
                    ? "Live mic ON — transmitting low-data audio (~24 kbps mono)."
                    : "Mic muted — zero voice packets sent.");
            }

            function getOrCreatePeerConnection(remotePeerId, createOffer) {
                if (peerConnections.has(remotePeerId)) {
                    return peerConnections.get(remotePeerId);
                }

                const pc = new RTCPeerConnection(rtcConfig);
                peerConnections.set(remotePeerId, pc);

                if (localStream && localStream.getAudioTracks().length > 0) {
                    localStream.getAudioTracks().forEach((track) => pc.addTrack(track, localStream));
                } else if (typeof pc.addTransceiver === "function") {
                    pc.addTransceiver("audio", { direction: "sendrecv" });
                }

                pc.ontrack = (event) => {
                    let audioEl = document.getElementById("audio_" + remotePeerId);
                    if (!audioEl && remoteAudioContainer) {
                        audioEl = document.createElement("audio");
                        audioEl.id = "audio_" + remotePeerId;
                        audioEl.autoplay = true;
                        audioEl.playsInline = true;
                        audioEl.muted = false;
                        audioEl.volume = 1.0;
                        remoteAudioContainer.appendChild(audioEl);
                    }
                    if (audioEl && event.streams && event.streams[0]) {
                        audioEl.srcObject = event.streams[0];
                        audioEl.play().then(() => {
                            syncEqualizer(true);
                        }).catch(() => {
                            setStatus("Tap anywhere on the screen to enable speaker audio.");
                        });
                    }
                };

                pc.onicecandidate = (event) => {
                    if (event.candidate && ws && ws.readyState === WebSocket.OPEN) {
                        ws.send(JSON.stringify({
                            type: "ice",
                            targetPeerId: remotePeerId,
                            candidate: event.candidate
                        }));
                    }
                };

                pc.onconnectionstatechange = () => {
                    if (pc.connectionState === "failed" || pc.connectionState === "closed") {
                        cleanupPeer(remotePeerId);
                    }
                };

                if (createOffer) {
                    createAndSendOffer(remotePeerId, pc).catch(() => {});
                }

                return pc;
            }

            async function flushPendingIce(remotePeerId, pc) {
                const queue = pendingIceByPeer.get(remotePeerId);
                if (!queue || queue.length === 0) {
                    return;
                }
                pendingIceByPeer.delete(remotePeerId);
                for (const candidate of queue) {
                    try {
                        await pc.addIceCandidate(new RTCIceCandidate(candidate));
                    } catch (e) {}
                }
            }

            function cleanupPeer(remotePeerId) {
                const pc = peerConnections.get(remotePeerId);
                if (pc) {
                    pc.close();
                    peerConnections.delete(remotePeerId);
                }
                pendingIceByPeer.delete(remotePeerId);
                const audioEl = document.getElementById("audio_" + remotePeerId);
                if (audioEl) {
                    audioEl.remove();
                }
                syncEqualizer(micUnmuted || peerConnections.size > 0);
            }

            function sendSyncState() {
                if (ws && ws.readyState === WebSocket.OPEN && isInRoom) {
                    ws.send(JSON.stringify({
                        type: "sync-state",
                        userId: currentUserId,
                        muted: !micUnmuted,
                        handRaised: handRaised
                    }));
                }
            }

            function connectSignaling() {
                clearTimeout(reconnectTimer);
                ws = new WebSocket(wsUrl);

                ws.onopen = () => {
                    setStatus(micUnmuted
                        ? "Connected to /ws/live-room — Live mic ON (~24 kbps mono)."
                        : "Connected to /ws/live-room — Real-time sync ready.");
                    sendSyncState();
                };

                ws.onmessage = async (event) => {
                    let msg;
                    try {
                        msg = JSON.parse(event.data);
                    } catch (e) {
                        return;
                    }

                    if (msg.type === "room-peers") {
                        selfPeerId = msg.selfPeerId;
                        if (Array.isArray(msg.peers)) {
                            for (const peer of msg.peers) {
                                if (peer.peerId && peer.peerId !== selfPeerId) {
                                    getOrCreatePeerConnection(peer.peerId, true);
                                }
                            }
                        }
                    } else if (msg.type === "peer-joined") {
                        if (msg.peerId && msg.peerId !== selfPeerId) {
                            getOrCreatePeerConnection(msg.peerId, false);
                            setStatus((msg.userName || "A member") + " joined the live room.");
                            sendSyncState();
                        }
                    } else if (msg.type === "peer-left") {
                        if (msg.peerId) {
                            cleanupPeer(msg.peerId);
                        }
                    } else if (msg.type === "offer" && msg.senderPeerId && msg.sdp) {
                        const pc = getOrCreatePeerConnection(msg.senderPeerId, false);
                        await pc.setRemoteDescription(new RTCSessionDescription(msg.sdp));
                        await flushPendingIce(msg.senderPeerId, pc);
                        const answer = await pc.createAnswer();
                        answer.sdp = limitOpusBitrate(answer.sdp, 24);
                        await pc.setLocalDescription(answer);
                        if (ws.readyState === WebSocket.OPEN) {
                            ws.send(JSON.stringify({
                                type: "answer",
                                targetPeerId: msg.senderPeerId,
                                sdp: pc.localDescription
                            }));
                        }
                    } else if (msg.type === "answer" && msg.senderPeerId && msg.sdp) {
                        const pc = peerConnections.get(msg.senderPeerId);
                        if (pc) {
                            await pc.setRemoteDescription(new RTCSessionDescription(msg.sdp));
                            await flushPendingIce(msg.senderPeerId, pc);
                        }
                    } else if (msg.type === "ice" && msg.senderPeerId && msg.candidate) {
                        const pc = peerConnections.get(msg.senderPeerId);
                        if (pc && pc.remoteDescription && pc.remoteDescription.type) {
                            try {
                                await pc.addIceCandidate(new RTCIceCandidate(msg.candidate));
                            } catch (e) {}
                        } else {
                            const list = pendingIceByPeer.get(msg.senderPeerId) || [];
                            list.push(msg.candidate);
                            pendingIceByPeer.set(msg.senderPeerId, list);
                        }
                    } else if ((msg.type === "mute-state" || msg.type === "sync-state") && msg.senderName) {
                        if (msg.userId) {
                            updateParticipantStatusBadge(msg.userId, Boolean(msg.muted));
                            if (typeof msg.handRaised === "boolean") {
                                updateParticipantHandBadge(msg.userId, msg.handRaised, msg.senderName);
                            }
                        }
                        if (msg.type === "mute-state") {
                            setStatus(msg.senderName + (msg.muted ? " muted their mic." : " turned mic ON."));
                        }
                    } else if (msg.type === "hand-state") {
                        if (msg.userId) {
                            updateParticipantHandBadge(msg.userId, Boolean(msg.handRaised), msg.senderName);
                        }
                        if (msg.senderName) {
                            setStatus(msg.senderName + (msg.handRaised ? " raised their hand ✋" : " lowered their hand."));
                        }
                    } else if (msg.type === "chat-message") {
                        appendChatMessageInstant(msg, true);
                    } else if (msg.type === "session-ended") {
                        resetRoomUiForNewSession();
                    }
                };

                ws.onclose = () => {
                    syncEqualizer(false);
                    setStatus("Signaling reconnecting for real-time voice & chat...");
                    reconnectTimer = setTimeout(connectSignaling, 1500);
                };

                ws.onerror = () => {
                    // onclose will trigger reconnect
                };
            }

            document.querySelectorAll('form.inline-form input[name="action"][value="stopRoom"]').forEach((input) => {
                const form = input.closest("form");
                if (form) {
                    form.addEventListener("submit", () => {
                        if (ws && ws.readyState === WebSocket.OPEN) {
                            ws.send(JSON.stringify({ type: "session-ended" }));
                        }
                        resetRoomUiForNewSession();
                    });
                }
            });

            if (liveMicBtn) {
                liveMicBtn.addEventListener("click", async () => {
                    await setMicActive(!micUnmuted, true);
                });
            }

            if (raiseHandBtn) {
                raiseHandBtn.addEventListener("click", async () => {
                    await toggleHandWithoutReload();
                });
            }

            if (pttBtn) {
                pttBtn.addEventListener("pointerdown", (e) => {
                    e.preventDefault();
                    pttBtn.classList.add("is-talking");
                    setMicActive(true, false);
                });
                const stopPtt = () => {
                    pttBtn.classList.remove("is-talking");
                    if (micUnmuted && initialMuted) {
                        setMicActive(false, false);
                    }
                };
                pttBtn.addEventListener("pointerup", stopPtt);
                pttBtn.addEventListener("pointerleave", stopPtt);
                pttBtn.addEventListener("pointercancel", stopPtt);
            }

            if (chatForm) {
                chatForm.addEventListener("submit", async (e) => {
                    unlockRemoteAudioPlayback();
                    const text = chatInput ? chatInput.value.trim() : "";
                    const pageVal = pinnedPageInput ? pinnedPageInput.value.trim() : "";
                    const file = mediaInput && mediaInput.files ? mediaInput.files[0] : null;
                    const replySenderVal = replyToSenderInput ? replyToSenderInput.value.trim() : "";
                    const replyTextVal = replyToTextInput ? replyToTextInput.value.trim() : "";

                    if (!text && !file) {
                        e.preventDefault();
                        return;
                    }
                    e.preventDefault();

                    const formData = new FormData();
                    formData.append("action", "sendChat");
                    if (text) formData.append("messageText", text);
                    if (pageVal) formData.append("pinnedPage", pageVal);
                    if (replySenderVal) formData.append("replyToSender", replySenderVal);
                    if (replyTextVal) formData.append("replyToText", replyTextVal);
                    if (file) formData.append("mediaFile", file);

                    try {
                        const res = await fetch(roomUrl, {
                            method: "POST",
                            headers: { "X-Requested-With": "fetch" },
                            body: formData,
                            credentials: "same-origin"
                        });
                        if (res.ok) {
                            const saved = await res.json();
                            const broadcastPayload = {
                                type: "chat-message",
                                senderName: saved.senderName || currentUserName || "Member",
                                senderRole: saved.senderRole || currentUserRole || "MEMBER",
                                text: saved.text || text,
                                pinnedPage: saved.pinnedPage || (pageVal ? Number(pageVal) : null),
                                replyToSender: saved.replyToSender || (replySenderVal || null),
                                replyToText: saved.replyToText || (replyTextVal || null),
                                attachment: saved.attachment || null
                            };
                            if (ws && ws.readyState === WebSocket.OPEN) {
                                ws.send(JSON.stringify(broadcastPayload));
                            }
                            appendChatMessageInstant(broadcastPayload, false);

                            if (chatInput) chatInput.value = "";
                            if (pinnedPageInput) pinnedPageInput.value = "";
                            if (mediaInput) mediaInput.value = "";
                            if (selectedMediaLabel) {
                                selectedMediaLabel.textContent = "Temp file (deleted on session end, max 15 MB)";
                            }
                            clearReplyTarget();
                        }
                    } catch (err) {
                        setStatus("Failed to send message/attachment. Please try again.");
                    }
                });
            }

            if (isInRoom) {
                syncTimer = setInterval(sendSyncState, 5000);
            }

            updateMicButtonUI();
            updateRaiseHandButtonUI();
            refreshRaisedHandsStripAndOrder();
            connectSignaling();
        })();
    </script>

</body>
</html>