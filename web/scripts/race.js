/* Lets the bars of a chart grow once the chart is in view. */

(() => {
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
        return;
    }

    const startChart = ({ target, isIntersecting }) => {
        if (isIntersecting) {
            target.classList.add("run");
            watcher.unobserve(target);
        }
    };

    const watcher = new IntersectionObserver(
        (entries) => entries.forEach(startChart), { threshold: 0.6 },
    );

    for (const chart of document.querySelectorAll(".bars")) {
        chart.classList.add("racing");
        watcher.observe(chart);
    }
})();
