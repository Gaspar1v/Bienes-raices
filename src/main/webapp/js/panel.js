document.addEventListener("DOMContentLoaded", function () {
    var lienzo = document.getElementById("graficoEstados");
    if (!lienzo || typeof Chart === "undefined") {
        return;
    }
    var etiquetas = lienzo.dataset.etiquetas.split("|");
    var valores = lienzo.dataset.valores.split("|").map(Number);
    new Chart(lienzo, {
        type: "bar",
        data: {
            labels: etiquetas,
            datasets: [{
                label: "Inmuebles",
                data: valores,
                backgroundColor: ["#1f7a6d", "#d9a441", "#4a6fa5", "#8a5cb8", "#9aa0a6"]
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: { legend: { display: false } },
            scales: { y: { beginAtZero: true, ticks: { precision: 0 } } }
        }
    });
});
