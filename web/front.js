/* Plays each film while it is on screen and runs the counters beside it. */

(() => {
    const root = document.documentElement;
    const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
    const halted = () => root.classList.contains("halted");
    const narrow = matchMedia("(max-width: 800px)");
    const scenes = [...document.querySelectorAll(".scene")];

    /* A picture that is gone means that this tab holds an older page, so it loads the new one. */
    const renewPage = async (event) => {
        if (event.target.tagName !== "IMG" || sessionStorage.getItem("renewed")) {
            return;
        }

        const answer = await fetch(location.href, { cache: "no-store" }).catch(() => null);

        if (answer && answer.ok) {
            sessionStorage.setItem("renewed", "yes");
            location.reload();
        }
    };

    addEventListener("error", renewPage, true);

    const film = new IntersectionObserver((seen) => {
        for (const { target, isIntersecting } of seen) {
            const video = target.querySelector("video");

            if (!video) {
                continue;
            }

            if (isIntersecting && !video.src && !still) {
                video.src = narrow.matches ? video.dataset.tall : video.dataset.wide;
                video.addEventListener("playing", () => video.classList.add("on"), { once: true });
            }

            video.near = isIntersecting;

            if (isIntersecting && !still && !halted()) {
                video.play().catch(() => {});
            } else {
                video.pause();
            }
        }
    }, { rootMargin: "25%" });

    const top = document.querySelector(".page-index .top");
    const credit = document.querySelector(".hero > .by");

    /* The menu stands on a picture with no ground, and gets one when text runs under it. */
    const groundMenu = () => {
        if (!top) {
            return;
        }

        const half = top.offsetHeight / 2;
        const isOnPicture = scenes.some((scene) => {
            const { top: start, bottom: end } = scene.getBoundingClientRect();

            return start < half && end > half && !scene.classList.contains("deep");
        });
        top.classList.toggle("over", scrollY > 80 && !isOnPicture);
        credit.classList.toggle("gone", credit.getBoundingClientRect().top < top.offsetHeight);
    };

    addEventListener("scroll", groundMenu, { passive: true });

    const depth = new IntersectionObserver((seen) => {
        for (const { target, isIntersecting } of seen) {
            const above = target.getBoundingClientRect().top < 0;
            target.closest(".scene").classList.toggle("deep", isIntersecting || above);
        }

        groundMenu();
    }, { rootMargin: "0px 0px 2% 0px" });

    const proof = new IntersectionObserver((seen) => {
        for (const { target, isIntersecting } of seen) {
            if (isIntersecting) {
                target.classList.add("seen");
                proof.unobserve(target);
            }
        }
    }, { rootMargin: "0px 0px -22% 0px" });

    const LARGEST = 2147483647;
    const EASE = 2.5;

    /* The zeros in front keep a number as wide as its last value, so nothing beside it moves. */
    const writeCount = (place, count, last) => {
        const digits = String(last).length;
        const text = String(count).padStart(digits, "0").replace(/\B(?=(\d{3})+$)/g, ",");
        const zeros = document.createElement("i");
        zeros.textContent = count ? text.match(/^[0,]*/)[0] : text;
        place.replaceChildren(zeros, text.slice(zeros.textContent.length));
    };

    const writeTime = (place, seconds) => {
        const pair = (value) => String(value).padStart(2, "0");
        place.textContent = `${pair(Math.floor(seconds / 60))}:${pair(seconds % 60)}`;
    };

    const slowDown = (share) => 1 - (1 - Math.min(1, share)) ** EASE;

    const countTo = (place, seconds, last) => {
        writeCount(place, Math.round(slowDown(seconds / 3) * last), last);

        return seconds < 3;
    };

    const readings = {
        ticks(place, seconds) {
            const at = seconds % 9;
            const isOver = at > 6;
            const count = Math.min(LARGEST, Math.floor((at / 5.6) ** 2.2 * LARGEST));
            writeCount(place, isOver ? LARGEST + 1 : count, LARGEST);
            place.parentElement.classList.toggle("wrong", isOver);

            return true;
        },
        cycles: (place, seconds) => countTo(place, seconds, 933000),
        cars: (place, seconds) => countTo(place, seconds, 134951),
        thrust(place, seconds) {
            writeTime(place, Math.round(slowDown(seconds / 4) * 660));

            return seconds < 4;
        },
    };

    const runReading = (place) => {
        const start = performance.now();
        const run = readings[place.dataset.reading];

        const step = () => {
            const goesOn = run(place, (performance.now() - start) / 1000);

            if (goesOn && place.isSeen && !halted()) {
                requestAnimationFrame(step);
            }
        };

        step();
    };

    const reading = new IntersectionObserver((seen) => {
        for (const { target, isIntersecting } of seen) {
            target.isSeen = isIntersecting;

            if (isIntersecting && !still && !halted()) {
                runReading(target);
            }
        }
    }, { threshold: 0.6 });

    const cover = new IntersectionObserver((seen) => {
        for (const { target, intersectionRatio } of seen) {
            target.covers = intersectionRatio > 0.99;
        }

        document.body.classList.toggle("covered", films.some((one) => one.covers));
    }, { threshold: [0.9, 0.995, 1] });

    const films = [...document.querySelectorAll(".film:not(.globe)")];
    films.forEach((one) => cover.observe(one));
    root.classList.add("moves");

    const halt = document.querySelector(".halt");

    if (halt && !still) {
        const show = () => {
            if (halted()) {
                document.querySelector(".sky")?.getAnimations().forEach((one) => one.finish());
            }

            halt.textContent = halted() ? "Start the motion" : "Stop the motion";

            for (const video of document.querySelectorAll(".film video")) {
                if (halted()) {
                    video.pause();
                } else if (video.near) {
                    video.play().catch(() => {});
                }
            }
        };
        halt.hidden = false;
        halt.addEventListener("click", () => {
            root.classList.toggle("halted");
            localStorage.setItem("halted", halted() ? "yes" : "");
            show();
        });
        root.classList.toggle("halted", localStorage.getItem("halted") === "yes");
        show();
    }

    narrow.addEventListener("change", () => {
        for (const video of document.querySelectorAll(".film video[src]")) {
            video.src = narrow.matches ? video.dataset.tall : video.dataset.wide;

            if (video.near && !halted()) {
                video.play().catch(() => {});
            }
        }
    });

    scenes.forEach((scene) => film.observe(scene));
    document.querySelectorAll(".scene .proof").forEach((one) => depth.observe(one));
    document.querySelectorAll(".proof").forEach((one) => proof.observe(one));
    document.querySelectorAll("[data-reading]").forEach((one) => reading.observe(one));
})();
