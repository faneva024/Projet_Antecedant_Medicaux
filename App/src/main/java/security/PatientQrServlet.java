package security;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.Paths;

import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

public class PatientQrServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String idValue = request.getParameter("id");
        long id;
        try {
            id = Long.parseLong(idValue);
        } catch (NumberFormatException | NullPointerException ex) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Identifiant patient invalide.");
            return;
        }
        if (id <= 0) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Identifiant patient invalide.");
            return;
        }

        String configuredRoot = getServletContext().getInitParameter("qrCodeRoot");
        if (configuredRoot == null || configuredRoot.trim().isEmpty()) {
            throw new ServletException("Le paramètre qrCodeRoot est absent du web.xml.");
        }

        Path root = Paths.get(configuredRoot).toAbsolutePath().normalize();
        Path qrFile = root.resolve(Long.toString(id)).resolve("qrcode")
                .resolve(id + "-qrcode.jpeg").normalize();
        if (!qrFile.startsWith(root) || !Files.isDirectory(root)
                || !Files.isRegularFile(qrFile, LinkOption.NOFOLLOW_LINKS)) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        Path realRoot = root.toRealPath();
        Path realQrFile = qrFile.toRealPath();
        if (!realQrFile.startsWith(realRoot)) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        response.setContentType("image/jpeg");
        response.setHeader("X-Content-Type-Options", "nosniff");
        response.setHeader("Cache-Control", "private, no-store");
        response.setContentLengthLong(Files.size(realQrFile));
        Files.copy(realQrFile, response.getOutputStream());
    }
}
