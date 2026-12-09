package pe.bienesraices.dao;

public record UsoPool(int activas, int inactivas, int esperando, int maximo) {

    public int porcentaje() {
        return maximo == 0 ? 0 : activas * 100 / maximo;
    }
}
