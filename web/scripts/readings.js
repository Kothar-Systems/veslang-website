(function () {
    var largestCount = 2147483647;
    var secondsOfACount = 3;
    var visibleReadings = new WeakSet();
    function slowDown(share) {
        return 1 - Math.pow(1 - Math.min(1, share), 2.5);
    };
    /** Zeros in front keep a number as wide as its last value, so nothing beside it moves. */
    function writeCount(place, count, lastCount) {
        var width = String(lastCount).length;
        var digits = String(count).padStart(width, '0');
        var text = digits.replace(/\B(?=(\d{3})+$)/g, ',');
        var zeros = document.createElement('i');
        zeros.textContent = count ? text.match(/^[0,]*/)[0] : text;
        return place.replaceChildren(zeros, text.slice(zeros.textContent.length));
    };
    function writeTwoDigits(number) {
        return String(number).padStart(2, '0');
    };
    function writeTime(place, seconds) {
        return place.textContent = writeTwoDigits(Math.floor(seconds / 60)) + ':' + writeTwoDigits(seconds % 60);
    };
    function countUpTo(lastCount) {
        return function (place, seconds) {
            var count = Math.round(slowDown(seconds / secondsOfACount) * lastCount);
            writeCount(place, count, lastCount);
            return seconds < secondsOfACount;
        };
    };
    function runTicks(place, seconds) {
        var moment = seconds % 9;
        var isOver = moment > 6;
        var count = Math.min(largestCount, Math.floor(Math.pow(moment / 5.6, 2.2) * largestCount));
        writeCount(place, isOver ? largestCount + 1 : count, largestCount);
        place.parentElement.classList.toggle('wrong', isOver);
        return true;
    };
    function runThrust(place, seconds) {
        writeTime(place, Math.round(slowDown(seconds / 4) * 660));
        return seconds < 4;
    };
    var runs = { ticks : runTicks,
                 thrust : runThrust,
                 cycles : countUpTo(933000),
                 cars : countUpTo(134951)
               };
    function runReading(place) {
        var run = runs[place.dataset.reading];
        var start = performance.now();
        function paintStep() {
            var goesOn = run(place, (performance.now() - start) / 1000);
            return goesOn && visibleReadings.has(place) && !isMotionHalted() ? requestAnimationFrame(paintStep) : null;
        };
        return paintStep();
    };
    function showReading(place) {
        visibleReadings.add(place);
        return !(isMotionReduced() || isMotionHalted()) ? runReading(place) : null;
    };
    function noteReading(entry) {
        return entry.isIntersecting ? showReading(entry.target) : visibleReadings['delete'](entry.target);
    };
    var watcher = new IntersectionObserver(function (entries) {
        return entries.forEach(noteReading);
    }, { threshold : 0.6 });
    return Array.from(document.querySelectorAll('[data-reading]')).forEach(function (place) {
        return watcher.observe(place);
    });
})();
