package pe.bienesraices.dao;

import java.sql.Connection;
import java.sql.SQLException;
import java.util.Optional;

import javax.sql.DataSource;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;

import net.bull.javamelody.JdbcWrapper;

public final class PoolConexiones implements FabricaConexion, AutoCloseable {
    private final HikariDataSource fuente;
    private final DataSource monitoreada;

    public PoolConexiones(String url, String usuario, String clave, int maximo) {
        HikariConfig cfg = new HikariConfig();
        cfg.setPoolName("bienes-raices");
        cfg.setJdbcUrl(url);
        cfg.setDriverClassName(driverDe(url));
        cfg.setUsername(usuario);
        cfg.setPassword(clave);
        cfg.setMaximumPoolSize(maximo);
        cfg.setMinimumIdle(Math.min(2, maximo));
        cfg.setConnectionTimeout(10_000);
        cfg.setIdleTimeout(300_000);
        cfg.setMaxLifetime(1_800_000);
        this.fuente = new HikariDataSource(cfg);
        this.monitoreada = JdbcWrapper.SINGLETON.createDataSourceProxy("bienes-raices", fuente);
    }

    @Override
    public Connection obtener() throws SQLException {
        return monitoreada.getConnection();
    }

    public int activas() {
        return fuente.getHikariPoolMXBean().getActiveConnections();
    }

    public int inactivas() {
        return fuente.getHikariPoolMXBean().getIdleConnections();
    }

    public int total() {
        return fuente.getHikariPoolMXBean().getTotalConnections();
    }

    public int maximo() {
        return fuente.getMaximumPoolSize();
    }

    public int esperando() {
        return fuente.getHikariPoolMXBean().getThreadsAwaitingConnection();
    }

    @Override
    public Optional<UsoPool> uso() {
        return Optional.of(new UsoPool(activas(), inactivas(), esperando(), maximo()));
    }

    static String driverDe(String url) {
        if (url.startsWith("jdbc:mysql:")) {
            return "com.mysql.cj.jdbc.Driver";
        }
        if (url.startsWith("jdbc:h2:")) {
            return "org.h2.Driver";
        }
        throw new IllegalArgumentException("Base de datos no soportada: " + url);
    }

    @Override
    public void close() {
        fuente.close();
    }
}
