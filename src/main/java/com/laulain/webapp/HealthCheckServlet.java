package com.laulain.webapp;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.io.PrintWriter;
import com.google.gson.Gson;
import com.google.gson.JsonObject;

/**
 * Health check endpoint for Kubernetes liveness and readiness probes
 */
@WebServlet(name = "HealthCheckServlet", urlPatterns = {"/health", "/health/*"})
public class HealthCheckServlet extends HttpServlet {
    
    private static final long serialVersionUID = 1L;
    private final Gson gson = new Gson();
    private boolean isReady = true;
    private long startTime = System.currentTimeMillis();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        String pathInfo = request.getPathInfo();
        
        if (pathInfo != null && pathInfo.equals("/ready")) {
            handleReadinessProbe(response);
        } else if (pathInfo != null && pathInfo.equals("/live")) {
            handleLivenessProbe(response);
        } else {
            handleGeneralHealth(response);
        }
    }

    private void handleLivenessProbe(HttpServletResponse response) throws IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        response.setStatus(HttpServletResponse.SC_OK);
        
        JsonObject jsonResponse = new JsonObject();
        jsonResponse.addProperty("status", "UP");
        jsonResponse.addProperty("check", "liveness");
        
        PrintWriter out = response.getWriter();
        out.print(gson.toJson(jsonResponse));
        out.flush();
    }

    private void handleReadinessProbe(HttpServletResponse response) throws IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        
        if (isReady) {
            response.setStatus(HttpServletResponse.SC_OK);
            
            JsonObject jsonResponse = new JsonObject();
            jsonResponse.addProperty("status", "READY");
            jsonResponse.addProperty("check", "readiness");
            
            PrintWriter out = response.getWriter();
            out.print(gson.toJson(jsonResponse));
            out.flush();
        } else {
            response.setStatus(HttpServletResponse.SC_SERVICE_UNAVAILABLE);
            
            JsonObject jsonResponse = new JsonObject();
            jsonResponse.addProperty("status", "NOT_READY");
            jsonResponse.addProperty("check", "readiness");
            
            PrintWriter out = response.getWriter();
            out.print(gson.toJson(jsonResponse));
            out.flush();
        }
    }

    private void handleGeneralHealth(HttpServletResponse response) throws IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        response.setStatus(HttpServletResponse.SC_OK);
        
        long uptime = System.currentTimeMillis() - startTime;
        long uptimeSeconds = uptime / 1000;
        
        JsonObject jsonResponse = new JsonObject();
        jsonResponse.addProperty("status", "UP");
        jsonResponse.addProperty("application", "Laulain Web Application");
        jsonResponse.addProperty("version", "1.0.0");
        jsonResponse.addProperty("uptime_seconds", uptimeSeconds);
        
        // Memory information
        Runtime runtime = Runtime.getRuntime();
        long totalMemory = runtime.totalMemory();
        long freeMemory = runtime.freeMemory();
        long usedMemory = totalMemory - freeMemory;
        
        JsonObject memoryInfo = new JsonObject();
        memoryInfo.addProperty("total_mb", totalMemory / (1024 * 1024));
        memoryInfo.addProperty("used_mb", usedMemory / (1024 * 1024));
        memoryInfo.addProperty("free_mb", freeMemory / (1024 * 1024));
        
        jsonResponse.add("memory", memoryInfo);
        
        PrintWriter out = response.getWriter();
        out.print(gson.toJson(jsonResponse));
        out.flush();
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        doGet(request, response);
    }
}
