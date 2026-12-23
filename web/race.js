/* Lets the bars of a chart grow for the same time once the chart is in view. */

(() => {
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
        return;
    }

    const charts = document.querySelectorAll(".bars");

    const start = new IntersectionObserver((seen) => {
        for (const { target, isIntersecting } of seen) {
            if (isIntersecting) {
                target.classList.add("run");
                start.unobserve(target);
            }
        }
    }, { threshold: 0.6 });

    for (const chart of charts) {
        chart.classList.add("racing");
        start.observe(chart);
    }
})();
