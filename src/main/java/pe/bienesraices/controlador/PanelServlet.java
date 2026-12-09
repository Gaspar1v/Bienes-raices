package pe.bienesraices.controlador;

import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import pe.bienesraices.modelo.CriterioBusqueda;
import pe.bienesraices.modelo.EstadoInmueble;
import pe.bienesraices.modelo.ModuloSistema;
import pe.bienesraices.modelo.UsuarioSesion;
import pe.bienesraices.seguridad.Permisos;

@WebServlet("/app/panel")
public class PanelServlet extends BaseServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        UsuarioSesion u = usuario(req);
        List<ModuloSistema> modulos = Permisos.modulos();
        long conAcceso = modulos.stream().filter(m -> m.permitidoPara(u.getRol())).count();
        long disponibles = modulos.stream().filter(ModuloSistema::activo).count();
        req.setAttribute("modulos", modulos);
        req.setAttribute("modulosConAcceso", conAcceso);
        req.setAttribute("modulosDisponibles", disponibles);
        req.setAttribute("minutosSesion", req.getSession().getMaxInactiveInterval() / 60);
        CriterioBusqueda todos = new CriterioBusqueda();
        todos.setSoloDisponibles(false);
        req.setAttribute("totalCartera", servicios().inmuebles().buscar(todos).size());
        req.setAttribute("totalDisponibles", servicios().inmuebles().buscar(new CriterioBusqueda()).size());
        Map<EstadoInmueble, Long> porEstado = servicios().inmuebles().contarPorEstado();
        req.setAttribute("graficoEtiquetas", porEstado.keySet().stream().map(EstadoInmueble::getEtiqueta)
                .collect(Collectors.joining("|")));
        req.setAttribute("graficoValores", porEstado.values().stream().map(String::valueOf)
                .collect(Collectors.joining("|")));
        vista("panel", req, res);
    }
}
