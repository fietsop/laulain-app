<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.time.LocalDateTime" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Laulain Web Application - Home</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 20px;
        }
        
        .container {
            background: white;
            border-radius: 20px;
            box-shadow: 0 20px 60px rgba(0, 0, 0, 0.3);
            padding: 50px;
            max-width: 800px;
            width: 100%;
            animation: slideIn 0.5s ease-out;
        }
        
        @keyframes slideIn {
            from {
                opacity: 0;
                transform: translateY(-30px);
            }
            to {
                opacity: 1;
                transform: translateY(0);
            }
        }
        
        .header {
            text-align: center;
            margin-bottom: 40px;
        }
        
        .logo {
            font-size: 60px;
            margin-bottom: 20px;
        }
        
        h1 {
            color: #667eea;
            font-size: 2.5em;
            margin-bottom: 10px;
        }
        
        .subtitle {
            color: #718096;
            font-size: 1.2em;
        }
        
        .info-section {
            background: linear-gradient(135deg, #f7fafc 0%, #edf2f7 100%);
            padding: 30px;
            border-radius: 15px;
            margin: 30px 0;
        }
        
        .info-row {
            display: flex;
            justify-content: space-between;
            padding: 15px 0;
            border-bottom: 1px solid #e2e8f0;
        }
        
        .info-row:last-child {
            border-bottom: none;
        }
        
        .info-label {
            font-weight: 600;
            color: #4a5568;
        }
        
        .info-value {
            color: #2d3748;
            font-weight: 500;
        }
        
        .endpoints {
            margin-top: 30px;
        }
        
        .endpoints h2 {
            color: #2d3748;
            margin-bottom: 20px;
            font-size: 1.5em;
        }
        
        .endpoint-card {
            background: white;
            border: 2px solid #e2e8f0;
            border-radius: 10px;
            padding: 20px;
            margin-bottom: 15px;
            transition: all 0.3s ease;
        }
        
        .endpoint-card:hover {
            border-color: #667eea;
            box-shadow: 0 5px 15px rgba(102, 126, 234, 0.2);
            transform: translateY(-2px);
        }
        
        .endpoint-url {
            color: #667eea;
            font-family: 'Courier New', monospace;
            font-weight: 600;
            margin-bottom: 8px;
            font-size: 1.1em;
        }
        
        .endpoint-desc {
            color: #718096;
            font-size: 0.95em;
        }
        
        .status-badge {
            display: inline-block;
            background: #48bb78;
            color: white;
            padding: 5px 15px;
            border-radius: 20px;
            font-size: 0.9em;
            font-weight: 600;
            margin-top: 20px;
        }
        
        .footer {
            text-align: center;
            margin-top: 40px;
            color: #a0aec0;
            font-size: 0.9em;
        }
        
        a {
            color: #667eea;
            text-decoration: none;
            font-weight: 600;
        }
        
        a:hover {
            text-decoration: underline;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <div class="logo">🚀</div>
            <h1>Laulain Web Application</h1>
            <p class="subtitle">Deployed on AWS EKS with Jenkins CI/CD Pipeline</p>
            <span class="status-badge">✓ Online</span>
        </div>
        
        <div class="info-section">
            <div class="info-row">
                <span class="info-label">Application Version:</span>
                <span class="info-value">1.0.0</span>
            </div>
            <div class="info-row">
                <span class="info-label">Server Time:</span>
                <span class="info-value">
                    <%= LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")) %>
                </span>
            </div>
            <div class="info-row">
                <span class="info-label">Session ID:</span>
                <span class="info-value"><%= session.getId().substring(0, 16) %>...</span>
            </div>
            <div class="info-row">
                <span class="info-label">Container Platform:</span>
                <span class="info-value">Docker + Kubernetes (EKS)</span>
            </div>
        </div>
        
        <div class="endpoints">
            <h2>Available Endpoints</h2>
            
            <div class="endpoint-card">
                <div class="endpoint-url">GET /hello</div>
                <div class="endpoint-desc">Main application endpoint with HTML response</div>
            </div>
            
            <div class="endpoint-card">
                <div class="endpoint-url">GET /hello?name=YourName</div>
                <div class="endpoint-desc">Personalized greeting with your name</div>
            </div>
            
            <div class="endpoint-card">
                <div class="endpoint-url">GET /api/hello?format=json</div>
                <div class="endpoint-desc">JSON API response with application information</div>
            </div>
            
            <div class="endpoint-card">
                <div class="endpoint-url">GET /health</div>
                <div class="endpoint-desc">Application health status with metrics</div>
            </div>
            
            <div class="endpoint-card">
                <div class="endpoint-url">GET /health/live</div>
                <div class="endpoint-desc">Kubernetes liveness probe endpoint</div>
            </div>
            
            <div class="endpoint-card">
                <div class="endpoint-url">GET /health/ready</div>
                <div class="endpoint-desc">Kubernetes readiness probe endpoint</div>
            </div>
        </div>
        
        <div class="footer">
            <p>Built by Alain Foryim | Deployed via Jenkins CI/CD Pipeline</p>
            <p style="margin-top: 10px;">
                <a href="/hello">Try Demo</a> | 
                <a href="/health">View Health</a>
            </p>
        </div>
    </div>
</body>
</html>
