(function () {
    function startChart(entry) {
        if (entry.isIntersecting) {
            entry.target.classList.add('run');
            return watcher.unobserve(entry.target);
        };
    };
    var watcher = new IntersectionObserver(function (entries) {
        return entries.forEach(startChart);
    }, { threshold : 0.6 });
    return !matchMedia('(prefers-reduced-motion: reduce)').matches ? Array.from(document.querySelectorAll('.bars')).forEach(function (chart) {
        chart.classList.add('racing');
        return watcher.observe(chart);
    }) : null;
})();
