package service;

import java.util.List;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import java.util.logging.Level;
import java.util.logging.Logger;

import org.springframework.beans.factory.DisposableBean;
import org.springframework.beans.factory.InitializingBean;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import model.QrQueueEvent;
import repository.QrQueueOutboxRepository;

@Service
public class QrQueueDispatcher implements InitializingBean, DisposableBean {
    private static final Logger LOGGER = Logger.getLogger(QrQueueDispatcher.class.getName());
    private final ScheduledExecutorService scheduler = Executors.newSingleThreadScheduledExecutor(
            runnable -> {
                Thread thread = new Thread(runnable, "qr-queue-dispatcher");
                thread.setDaemon(true);
                return thread;
            });

    @Autowired
    private QrQueueOutboxRepository repository;

    @Autowired
    private RabbitMqPublisher publisher;

    @Override
    public void afterPropertiesSet() {
        scheduler.scheduleWithFixedDelay(this::dispatchPendingEvents, 0, 5, TimeUnit.SECONDS);
    }

    public void dispatchPendingEvents() {
        try {
            List<QrQueueEvent> events = repository.findPending();
            for (QrQueueEvent event : events) {
                try {
                    publisher.publishPatientEvent(event.patientId(), event.eventType());
                    repository.markPublished(event.id());
                } catch (RuntimeException error) {
                    LOGGER.log(Level.SEVERE,
                            "Échec de publication de l'événement QR " + event.id()
                                    + "; il sera réessayé au prochain passage.",
                            error);
                    return;
                }
            }
        } catch (RuntimeException error) {
            LOGGER.log(Level.SEVERE,
                    "Impossible de lire les événements QR en attente; nouvelle tentative dans 5 secondes.",
                    error);
        }
    }

    @Override
    public void destroy() {
        scheduler.shutdownNow();
    }
}
