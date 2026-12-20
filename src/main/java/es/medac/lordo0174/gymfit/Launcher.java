package es.medac.lordo0174.gymfit;

/**
 * Clase con el método {@code main} que se indica en el JAR ejecutable (Main-Class del MANIFEST).
 *
 * <p>No puede ser {@link GymFitApp}: si la clase principal de un JAR extiende de
 * {@code javafx.application.Application} y JavaFX va dentro del propio JAR (en el classpath, no
 * como módulos), Java se niega a arrancar con «JavaFX runtime components are missing».
 * Esta clase no extiende de nada, así que el JAR arranca con un simple {@code java -jar}.</p>
 */
public final class Launcher {

    private Launcher() {
    }

    public static void main(String[] args) {
        GymFitApp.main(args);
    }
}
