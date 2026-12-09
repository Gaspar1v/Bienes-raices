package pe.bienesraices.servicio;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.sql.SQLException;

import org.junit.jupiter.api.Test;

import pe.bienesraices.BaseDatosPrueba;
import pe.bienesraices.dao.PoolConexiones;
import pe.bienesraices.dao.UsoPool;

class SaludServiceTest {

    @Test
    void reportaUpCuandoLaBaseDeDatosResponde() throws Exception {
        SaludService.Estado estado = new SaludService(BaseDatosPrueba.nueva()).consultar();
        assertTrue(estado.isSaludable());
        assertTrue(estado.aJson().contains("\"estado\":\"UP\""));
        assertTrue(estado.memoriaMaximaMb() > 0);
    }

    @Test
    void reportaDownCuandoLaBaseDeDatosNoResponde() {
        SaludService.Estado estado = new SaludService(() -> {
            throw new SQLException("sin conexión");
        }).consultar();
        assertFalse(estado.isSaludable());
        assertTrue(estado.aJson().contains("\"baseDatos\":\"DOWN\""));
    }

    @Test
    void incluyeElUsoDelPoolDeConexiones() {
        try (PoolConexiones pool = new PoolConexiones("jdbc:h2:mem:salud_pool;DB_CLOSE_DELAY=-1", "sa", "", 4)) {
            SaludService.Estado estado = new SaludService(pool).consultar();
            assertTrue(estado.isSaludable());
            assertEquals(4, estado.pool().maximo());
            assertEquals(0, estado.pool().esperando());
            assertTrue(estado.aJson().contains("\"pool\":{\"activas\":"));
            assertTrue(estado.aJson().endsWith("}}"));
        }
    }

    @Test
    void calculaElPorcentajeDeUsoDelPool() {
        assertEquals(50, new UsoPool(5, 5, 0, 10).porcentaje());
        assertEquals(0, new UsoPool(0, 0, 0, 0).porcentaje());
    }
}
