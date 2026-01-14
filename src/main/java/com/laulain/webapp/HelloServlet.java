package com.laulain.webapp;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.io.PrintWriter;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import com.google.gson.Gson;
import com.google.gson.JsonObject;

/**
 * Main servlet for the Laulain Web Application
 * Handles requests to /hello endpoint
 */
@WebServlet(name = "HelloServlet", urlPatterns = {"/hello", "/api/hello"})
public class HelloServlet extends HttpServlet {
    
    private static final long serialVersionUID = 1L;
    private int visitCount = 0;
    private final Gson gson = new Gson();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        visitCount++;
        
        String format = request.getParameter("format");
        String name = request.getParameter("name");
        
        if (name == null || name.trim().isEmpty()) {
            name = "Visitor";
        }

        if ("json".equalsIgnoreCase(format)) {
            handleJsonResponse(response, name);
        } else {
            handleHtmlResponse(response, name);
        }
    }

    private void handleJsonResponse(HttpServletResponse response, String name) 
            throws IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        
        JsonObject jsonResponse = new JsonObject();
        jsonResponse.addProperty("message", "Hello, " + name + "!");
        jsonResponse.addProperty("application", "Laulain Web Application");
        jsonResponse.addProperty("version", "1.0.0");
        jsonResponse.addProperty("timestamp", getCurrentTimestamp());
        jsonResponse.addProperty("visitCount", visitCount);
        jsonResponse.addProperty("status", "success");
        
        PrintWriter out = response.getWriter();
        out.print(gson.toJson(jsonResponse));
        out.flush();
    }

    private void handleHtmlResponse(HttpServletResponse response, String name) 
            throws IOException {
        response.setContentType("text/html");
        response.setCharacterEncoding("UTF-8");
        
        PrintWriter out = response.getWriter();
        out.println("<!DOCTYPE html>");
        out.println("<html>");
        out.println("<head>");
        out.println("<title>Laulain Web Application</title>");
        out.println("<style>");
        out.println("body { font-family: Arial, sans-serif; margin: 50px; background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); }");
        out.println(".container { background: white; padding: 40px; border-radius: 10px; box-shadow: 0 4px 6px rgba(0,0,0,0.1); max-width: 600px; margin: 0 auto; }");
        out.println("h1 { color: #667eea; margin-bottom: 20px; }");
        out.println(".info { background: #f7fafc; padding: 15px; border-radius: 5px; margin: 10px 0; }");
        out.println(".label { font-weight: bold; color: #4a5568; }");
        out.println(".value { color: #2d3748; }");
        out.println("</style>");
        out.println("</head>");
        out.println("<body>");
        out.println("<div class='container'>");
        out.println("<h1>🎉 Welcome to Laulain Web Application!</h1>");
        out.println("<div class='info'>");
        out.println("<p><span class='label'>Greeting:</span> <span class='value'>Hello, " + name + "!</span></p>");
        out.println("<p><span class='label'>Current Time:</span> <span class='value'>" + getCurrentTimestamp() + "</span></p>");
        out.println("<p><span class='label'>Visit Count:</span> <span class='value'>" + visitCount + "</span></p>");
        out.println("<p><span class='label'>Version:</span> <span class='value'>1.0.0</span></p>");
        out.println("<p><span class='label'>Deployed on:</span> <span class='value'>AWS EKS with Jenkins CI/CD</span></p>");
        out.println("</div>");
        out.println("<p style='margin-top: 20px;'><small>Try: <code>/hello?name=YourName</code> or <code>/hello?format=json</code></small></p>");
        out.println("</div>");
        out.println("</body>");
        out.println("</html>");
        out.flush();
    }

    private String getCurrentTimestamp() {
        LocalDateTime now = LocalDateTime.now();
        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
        return now.format(formatter);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        doGet(request, response);
    }
}
