/* Plays each film while it is on screen and runs the counters beside it. */

(() => {
    const root = document.documentElement;
    const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
    const halted = () => root.classList.contains("halted");
    const narrow = matchMedia("(max-width: 800px)");
    const scenes = [...document.querySelectorAll(".scene")];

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

    const depth = new IntersectionObserver((seen) => {
        for (const { target, isIntersecting } of seen) {
            const above = target.getBoundingClientRect().top < 0;
            target.closest(".scene").classList.toggle("deep", isIntersecting || above);
        }
    }, { rootMargin: "0px 0px 4% 0px" });

    const proof = new IntersectionObserver((seen) => {
        for (const { target, isIntersecting } of seen) {
            if (isIntersecting) {
                target.classList.add("seen");
                proof.unobserve(target);
            }
        }
    }, { rootMargin: "0px 0px -22% 0px" });

    const counters = {
        ticks(place, seconds) {
            const at = seconds % 9;
            const over = at > 6;
            const top = 2147483647;
            const count = over ? -top - 1 : Math.min(top, Math.floor((at / 5.6) ** 2.2 * top));
            place.textContent = count.toLocaleString("en-US");
            place.parentElement.classList.toggle("wrong", over);
        },
        waiting(place, seconds) {
            const whole = Math.floor(seconds);
            const pair = (value) => String(value).padStart(2, "0");
            place.textContent = `${pair(Math.floor(whole / 60))}:${pair(whole % 60)}`;
        },
    };

    const count = new IntersectionObserver((seen) => {
        for (const { target, isIntersecting } of seen) {
            const run = counters[target.dataset.count];
            clearInterval(target.timer);

            if (isIntersecting && !still && !halted()) {
                target.from ??= performance.now();
                const step = () => run(target, (performance.now() - target.from) / 1000);
                target.timer = setInterval(step, 40);
            }
        }
    });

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

    const top = document.querySelector(".page-index .top");
    let before = scrollY;

    if (top) {
        addEventListener("scroll", () => {
            const down = scrollY > before + 4;
            const up = scrollY < before - 4;

            if (down || up) {
                top.classList.toggle("away", down && scrollY > 200);
                before = scrollY;
            }

            top.classList.toggle("over", scrollY > 200);
        }, { passive: true });
    }

    scenes.forEach((scene) => film.observe(scene));
    document.querySelectorAll(".scene .proof").forEach((one) => depth.observe(one));
    document.querySelectorAll(".proof").forEach((one) => proof.observe(one));
    document.querySelectorAll("[data-count]").forEach((one) => count.observe(one));
})();
