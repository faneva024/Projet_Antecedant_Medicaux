package security;

import java.io.IOException;
import java.util.Arrays;

import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.springframework.web.context.WebApplicationContext;
import org.springframework.web.context.support.WebApplicationContextUtils;

import model.UtilisateurSession;
import service.AuthentificationService;

public class AuthentificationServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private AuthentificationService authentificationService;
    private String userSessionKey;
    private String roleSessionKey;

    @Override
    public void init() throws ServletException {
        WebApplicationContext context = WebApplicationContextUtils
                .getRequiredWebApplicationContext(getServletContext());
        authentificationService = context.getBean(AuthentificationService.class);
        userSessionKey = getServletContext().getInitParameter("sessionName");
        roleSessionKey = getServletContext().getInitParameter("sessionRoleName");
        if (userSessionKey == null || roleSessionKey == null) {
            throw new ServletException("Les paramètres de session utilisateur et rôle sont requis.");
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if ("/logout".equals(request.getServletPath())) {
            logout(request, response);
            return;
        }
        request.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if ("/logout".equals(request.getServletPath())) {
            logout(request, response);
            return;
        }
        request.setCharacterEncoding("UTF-8");
        char[] password = request.getParameter("motDePasse") == null
                ? new char[0] : request.getParameter("motDePasse").toCharArray();
        try {
            UtilisateurSession user = authentificationService.authentifier(
                    request.getParameter("identifiant"), password);
            if (user == null) {
                request.setAttribute("error", "Identifiant ou mot de passe incorrect.");
                request.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(request, response);
                return;
            }

            HttpSession oldSession = request.getSession(false);
            if (oldSession != null) {
                oldSession.invalidate();
            }
            HttpSession session = request.getSession(true);
            session.setAttribute(userSessionKey, user);
            session.setAttribute(roleSessionKey, user.getRole().name());
            if (user.getRole() == model.Role.PATIENT) {
                response.sendRedirect(request.getContextPath() + "/patient/view?id=" + user.getId());
            } else {
                response.sendRedirect(request.getContextPath() + "/patient");
            }
        } finally {
            Arrays.fill(password, '\0');
        }
    }

    private void logout(HttpServletRequest request, HttpServletResponse response) throws IOException {
        HttpSession session = request.getSession(false);
        if (session != null) {
            session.invalidate();
        }
        response.sendRedirect(request.getContextPath() + "/login");
    }
}
