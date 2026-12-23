/* Runs the large numbers beside the scenes. */

(() => {
    const LARGEST_COUNT = 2147483647;
    const SECONDS_OF_A_COUNT = 3;
    const visibleReadings = new WeakSet();

    const slowDown = (share) => 1 - (1 - Math.min(1, share)) ** 2.5;

    /* Zeros in front keep a number as wide as its last value, so nothing beside it moves. */
    const writeCount = (place, count, lastCount) => {
        const digits = String(count).padStart(String(lastCount).length, "0");
        const text = digits.replace(/\B(?=(\d{3})+$)/g, ",");
        const zeros = document.createElement("i");

        zeros.textContent = count ? text.match(/^[0,]*/)[0] : text;
        place.replaceChildren(zeros, text.slice(zeros.textContent.length));
    };

    const writeTime = (place, seconds) => {
        const minutes = String(Math.floor(seconds / 60)).padStart(2, "0");
        const rest = String(seconds % 60).padStart(2, "0");

        place.textContent = `${minutes}:${rest}`;
    };

    const countUpTo = (lastCount) => (place, seconds) => {
        const count = Math.round(slowDown(seconds / SECONDS_OF_A_COUNT) * lastCount);

        writeCount(place, count, lastCount);

        return seconds < SECONDS_OF_A_COUNT;
    };

    const runTicks = (place, seconds) => {
        const moment = seconds % 9;
        const isOver = moment > 6;
        const count = Math.min(LARGEST_COUNT, Math.floor((moment / 5.6) ** 2.2 * LARGEST_COUNT));

        writeCount(place, isOver ? LARGEST_COUNT + 1 : count, LARGEST_COUNT);
        place.parentElement.classList.toggle("wrong", isOver);

        return true;
    };

    const runThrust = (place, seconds) => {
        writeTime(place, Math.round(slowDown(seconds / 4) * 660));

        return seconds < 4;
    };

    /* Each takes its place and the seconds since it began, and says whether it goes on. */
    const RUNS = {
        ticks: runTicks,
        thrust: runThrust,
        cycles: countUpTo(933000),
        cars: countUpTo(134951),
    };

    const runReading = (place) => {
        const run = RUNS[place.dataset.reading];
        const start = performance.now();

        const paintStep = () => {
            const goesOn = run(place, (performance.now() - start) / 1000);

            if (goesOn && visibleReadings.has(place) && !isMotionHalted()) {
                requestAnimationFrame(paintStep);
            }
        };

        paintStep();
    };

    const noteReading = ({ target, isIntersecting }) => {
        if (!isIntersecting) {
            visibleReadings.delete(target);

            return;
        }

        visibleReadings.add(target);

        if (!isMotionReduced() && !isMotionHalted()) {
            runReading(target);
        }
    };

    const watcher = new IntersectionObserver(
        (entries) => entries.forEach(noteReading), { threshold: 0.6 },
    );

    document.querySelectorAll("[data-reading]").forEach((place) => watcher.observe(place));
})();
