package pe.bienesraices.servicio;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.sql.SQLException;

import org.junit.jupiter.api.Test;

import pe.bienesraices.BaseDatosPrueba;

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
}
