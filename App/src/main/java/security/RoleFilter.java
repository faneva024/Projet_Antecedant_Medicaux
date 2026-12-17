package security;

import java.io.IOException;

import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.FilterConfig;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Role;
import model.UtilisateurSession;


public class RoleFilter implements Filter {
    
    private String userSessionName;
    private String roleSessionName;

    @Override
    public void init(FilterConfig config) {
        userSessionName = config.getServletContext().getInitParameter("sessionName");
        roleSessionName = config.getServletContext().getInitParameter("sessionRoleName");
        if (userSessionName == null || roleSessionName == null) {
            throw new IllegalStateException("Les paramètres de session utilisateur et rôle sont requis.");
        }
    }

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest httpRequest = (HttpServletRequest) request;
        HttpServletResponse httpResponse = (HttpServletResponse) response;
        String path = httpRequest.getRequestURI().substring(httpRequest.getContextPath().length());

        if ("GET".equalsIgnoreCase(httpRequest.getMethod())
                && "/patient/public/view".equals(path)) {
            chain.doFilter(request, response);
            return;
        }

        if ("/login".equals(path) || "/logout".equals(path)) {
            chain.doFilter(request, response);
            return;
        }

        HttpSession session = httpRequest.getSession(false);
        Object sessionUser = session == null ? null : session.getAttribute(userSessionName);
        Object sessionRole = session == null ? null : session.getAttribute(roleSessionName);
        if (!(sessionUser instanceof UtilisateurSession) || !(sessionRole instanceof String)) {
            httpResponse.sendRedirect(httpRequest.getContextPath() + "/login");
            return;
        }

        UtilisateurSession user = (UtilisateurSession) sessionUser;
        if (!user.getRole().name().equals(sessionRole)) {
            httpResponse.sendError(HttpServletResponse.SC_FORBIDDEN);
            return;
        }
        if ("/qr/patient".equals(path)) {
            if (!"GET".equalsIgnoreCase(httpRequest.getMethod())) {
                httpResponse.sendError(HttpServletResponse.SC_METHOD_NOT_ALLOWED);
                return;
            }
            // Un medecin voit tous les QR codes ; un patient ne voit que le sien.
            boolean autorise = user.getRole() == Role.MEDECIN
                    || (user.getRole() == Role.PATIENT
                        && String.valueOf(user.getId()).equals(httpRequest.getParameter("id")));
            if (!autorise) {
                httpResponse.sendError(HttpServletResponse.SC_FORBIDDEN);
                return;
            }
            chain.doFilter(request, response);
            return;
        }
        if (user.getRole() == Role.PATIENT) {
            if ("/".equals(path) || "/patient".equals(path)) {
                redirectToOwnFile(httpRequest, httpResponse, user);
                return;
            }
            if (!"/patient/view".equals(path) || !"GET".equalsIgnoreCase(httpRequest.getMethod())
                    || user.getId() <= 0) {
                httpResponse.sendError(HttpServletResponse.SC_FORBIDDEN);
                return;
            }
            String requestedId = httpRequest.getParameter("id");
            if (!String.valueOf(user.getId()).equals(requestedId)) {
                httpResponse.sendError(HttpServletResponse.SC_FORBIDDEN);
                return;
            }
        }

        chain.doFilter(request, response);
    }

    private void redirectToOwnFile(HttpServletRequest request, HttpServletResponse response,
            UtilisateurSession user) throws IOException {
        response.sendRedirect(request.getContextPath() + "/patient/view?id=" + user.getId());
    }

    @Override
    public void destroy() {}
}
