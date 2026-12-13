package service;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.util.Base64;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;

import org.springframework.stereotype.Service;

@Service
public class RabbitMqPublisher {
    private static final HttpClient HTTP_CLIENT = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(5))
            .version(HttpClient.Version.HTTP_1_1)
            .build();
    private static final Pattern QUEUE_NAME = Pattern.compile("[A-Za-z0-9._-]{1,128}");
    private static final Pattern ROUTED_RESPONSE = Pattern.compile("\"routed\"\\s*:\\s*true");

    public void publishPatientEvent(long patientId, String eventType) {
        if (patientId <= 0) {
            throw new IllegalArgumentException("L'identifiant patient doit être positif.");
        }
        if (!"PATIENT_CREATED".equals(eventType) && !"PATIENT_DELETED".equals(eventType)) {
            throw new IllegalArgumentException("Type d'événement patient invalide.");
        }

        Settings settings = loadSettings();
        ensureQueue(settings, settings.queue + ".dead", "{}");
        String deadLetterArguments = "{\"x-dead-letter-exchange\":\"\","
                + "\"x-dead-letter-routing-key\":\"" + settings.queue + ".dead\"}";
        ensureQueue(settings, settings.queue, deadLetterArguments);

        String message = "{\"properties\":{\"delivery_mode\":2,"
                + "\"content_type\":\"application/json\"},"
                + "\"routing_key\":\"" + settings.queue + "\","
                + "\"payload\":\"{\\\"event_type\\\":\\\"" + eventType
                + "\\\",\\\"patient_id\\\":" + patientId + "}\","
                + "\"payload_encoding\":\"string\"}";
        HttpResponse<String> response = send(settings, "/api/exchanges/"
                + pathSegment(settings.virtualHost) + "/amq.default/publish",
                "POST", message);
        if (response.statusCode() != 200 || !ROUTED_RESPONSE.matcher(response.body()).find()) {
            throw new IllegalStateException(
                    "RabbitMQ n'a pas accepté l'événement QR du patient " + patientId
                            + " (HTTP " + response.statusCode() + ").");
        }
    }

    private void ensureQueue(Settings settings, String queueName, String arguments) {
        if (!QUEUE_NAME.matcher(queueName).matches()) {
            throw new IllegalStateException("Nom de queue RabbitMQ invalide.");
        }
        String body = "{\"durable\":true,\"auto_delete\":false,\"arguments\":" + arguments + "}";
        HttpResponse<String> response = send(settings,
                "/api/queues/" + pathSegment(settings.virtualHost) + "/" + pathSegment(queueName),
                "PUT", body);
        if (response.statusCode() != 201 && response.statusCode() != 204) {
            throw new IllegalStateException(
                    "Impossible de préparer la queue RabbitMQ " + queueName
                            + " (HTTP " + response.statusCode() + ").");
        }
    }

    private HttpResponse<String> send(Settings settings, String path, String method, String body) {
        HttpRequest request = HttpRequest.newBuilder(URI.create(settings.apiUrl + path))
                .timeout(Duration.ofSeconds(10))
                .header("Authorization", settings.authorization)
                .header("Content-Type", "application/json")
                .method(method, HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8))
                .build();
        try {
            return HTTP_CLIENT.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
        } catch (IOException ex) {
            throw new IllegalStateException("Connexion à l'API RabbitMQ impossible.", ex);
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("L'envoi vers RabbitMQ a été interrompu.", ex);
        }
    }

    private Settings loadSettings() {
        Map<String, String> fileValues = readConfigFile();
        String apiUrl = setting("RABBITMQ_API_URL", fileValues);
        String username = setting("RABBITMQ_USER", fileValues);
        String password = setting("RABBITMQ_PASSWORD", fileValues);
        String virtualHost = setting("RABBITMQ_VHOST", fileValues);
        String queue = setting("RABBITMQ_QUEUE", fileValues);

        if (apiUrl == null || username == null || password == null
                || virtualHost == null || queue == null) {
            throw new IllegalStateException("RABBITMQ_API_URL, RABBITMQ_USER, RABBITMQ_PASSWORD, "
                    + "RABBITMQ_VHOST et RABBITMQ_QUEUE sont requis.");
        }
        URI apiUri = URI.create(apiUrl);
        if (!("http".equalsIgnoreCase(apiUri.getScheme()) || "https".equalsIgnoreCase(apiUri.getScheme()))
                || apiUri.getHost() == null || apiUri.getRawQuery() != null
                || apiUri.getRawFragment() != null) {
            throw new IllegalStateException("RABBITMQ_API_URL doit être une URL HTTP(S) valide.");
        }
        if (virtualHost.isEmpty() || queue.length() > 123 || !QUEUE_NAME.matcher(queue).matches()) {
            throw new IllegalStateException("RABBITMQ_VHOST ou RABBITMQ_QUEUE est invalide.");
        }

        String baseUrl = apiUrl.replaceAll("/+$", "");
        String credentials = username + ":" + password;
        String authorization = "Basic " + Base64.getEncoder().encodeToString(
                credentials.getBytes(StandardCharsets.UTF_8));
        return new Settings(baseUrl, authorization, virtualHost, queue);
    }

    private Map<String, String> readConfigFile() {
        String configPath = System.getenv("RABBITMQ_CONFIG_FILE");
        if (configPath == null || configPath.trim().isEmpty()) {
            return Map.of();
        }
        try {
            List<String> lines = Files.readAllLines(Path.of(configPath), StandardCharsets.UTF_8);
            Map<String, String> values = new HashMap<>();
            for (String line : lines) {
                String trimmed = line.trim();
                if (trimmed.isEmpty() || trimmed.startsWith("#")) {
                    continue;
                }
                int separator = trimmed.indexOf('=');
                if (separator <= 0) {
                    continue;
                }
                String key = trimmed.substring(0, separator).trim();
                String value = trimmed.substring(separator + 1).trim();
                if (value.length() >= 2
                        && ((value.startsWith("\"") && value.endsWith("\""))
                                || (value.startsWith("'") && value.endsWith("'")))) {
                    value = value.substring(1, value.length() - 1);
                }
                values.put(key, value);
            }
            return values;
        } catch (IOException ex) {
            throw new IllegalStateException("Impossible de lire la configuration RabbitMQ.", ex);
        }
    }

    private String setting(String name, Map<String, String> fileValues) {
        String environmentValue = System.getenv(name);
        if (environmentValue != null && !environmentValue.trim().isEmpty()) {
            return environmentValue.trim();
        }
        String fileValue = fileValues.get(name);
        return fileValue == null || fileValue.trim().isEmpty() ? null : fileValue.trim();
    }

    private String pathSegment(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8).replace("+", "%20");
    }

    private static final class Settings {
        private final String apiUrl;
        private final String authorization;
        private final String virtualHost;
        private final String queue;

        private Settings(String apiUrl, String authorization, String virtualHost, String queue) {
            this.apiUrl = apiUrl;
            this.authorization = authorization;
            this.virtualHost = virtualHost;
            this.queue = queue;
        }
    }
}
