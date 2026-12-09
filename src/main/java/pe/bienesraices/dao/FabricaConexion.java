package pe.bienesraices.dao;

import java.sql.Connection;
import java.sql.SQLException;
import java.util.Optional;

@FunctionalInterface
public interface FabricaConexion {
    Connection obtener() throws SQLException;

    default Optional<UsoPool> uso() {
        return Optional.empty();
    }
}
