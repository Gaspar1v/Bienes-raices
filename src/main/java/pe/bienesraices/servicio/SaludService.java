package pe.bienesraices.servicio;

import java.lang.management.ManagementFactory;
import java.sql.Connection;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.Locale;
import java.util.concurrent.TimeUnit;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import com.google.common.base.Preconditions;
import com.google.common.base.Stopwatch;

import pe.bienesraices.dao.FabricaConexion;

public class SaludService {
    static final long LIMITE_BASE_DATOS_MS = 1_000;
    private static final long MEGABYTE = 1024L * 1024L;
    private static final Logger LOG = LoggerFactory.getLogger(SaludService.class);

    public record Estado(boolean baseDatosDisponible, long milisegundosBaseDatos, long memoriaUsadaMb,
                         long memoriaMaximaMb, long minutosActivo) {

        public boolean isSaludable() {
            return baseDatosDisponible && milisegundosBaseDatos <= LIMITE_BASE_DATOS_MS;
        }

        public String aJson() {
            return String.format(Locale.ROOT,
                    "{\"estado\":\"%s\",\"baseDatos\":\"%s\",\"msBaseDatos\":%d,\"memoriaUsadaMb\":%d,"
                    + "\"memoriaMaximaMb\":%d,\"minutosActivo\":%d}",
                    isSaludable() ? "UP" : "DOWN", baseDatosDisponible ? "UP" : "DOWN", milisegundosBaseDatos,
                    memoriaUsadaMb, memoriaMaximaMb, minutosActivo);
        }
    }

    private final FabricaConexion conexiones;

    public SaludService(FabricaConexion conexiones) {
        this.conexiones = Preconditions.checkNotNull(conexiones, "conexiones");
    }

    public Estado consultar() {
        Stopwatch reloj = Stopwatch.createStarted();
        boolean disponible;
        try (Connection cn = conexiones.obtener();
             Statement st = cn.createStatement()) {
            st.execute("SELECT 1");
            disponible = true;
        } catch (SQLException e) {
            LOG.error("La base de datos no responde: {}", e.getMessage());
            disponible = false;
        }
        long ms = reloj.elapsed(TimeUnit.MILLISECONDS);
        if (disponible && ms > LIMITE_BASE_DATOS_MS) {
            LOG.warn("La base de datos respondió en {} ms", ms);
        }
        Runtime jvm = Runtime.getRuntime();
        long usada = (jvm.totalMemory() - jvm.freeMemory()) / MEGABYTE;
        long maxima = jvm.maxMemory() / MEGABYTE;
        long minutos = ManagementFactory.getRuntimeMXBean().getUptime() / 60_000;
        return new Estado(disponible, ms, usada, maxima, minutos);
    }
}
