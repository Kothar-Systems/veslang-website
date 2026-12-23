/* Plays each film while it is near the screen. */

(() => {
    const narrow = matchMedia("(max-width: 800px)");
    const films = [...document.querySelectorAll(".film")];
    const nearVideos = new Set();
    const coveringFilms = new Set();

    const pickSource = (video) => (narrow.matches ? video.dataset.tall : video.dataset.wide);

    const loadVideo = (video) => {
        video.src = pickSource(video);
        video.addEventListener("playing", () => video.classList.add("on"), { once: true });
    };

    /* A browser that saves power may refuse to play, and the still picture stays. */
    const playVideo = (video) => video.play().catch(() => {});

    const updateVideo = (video) => {
        if (nearVideos.has(video) && !isMotionReduced() && !isMotionHalted()) {
            playVideo(video);
        } else {
            video.pause();
        }
    };

    const noteNear = ({ target, isIntersecting }) => {
        const video = target.querySelector("video");

        if (!video) {
            return;
        }

        if (isIntersecting) {
            nearVideos.add(video);
        } else {
            nearVideos.delete(video);
        }

        if (isIntersecting && !video.src && !isMotionReduced()) {
            loadVideo(video);
        }

        updateVideo(video);
    };

    const noteCover = ({ target, intersectionRatio }) => {
        if (intersectionRatio > 0.99) {
            coveringFilms.add(target);
        } else {
            coveringFilms.delete(target);
        }

        document.body.classList.toggle("covered", coveringFilms.size > 0);
    };

    const changeSources = () => {
        for (const video of document.querySelectorAll(".film video[src]")) {
            video.src = pickSource(video);
            updateVideo(video);
        }
    };

    const updateMotion = () => {
        document.querySelectorAll(".film video[src]").forEach(updateVideo);

        if (isMotionHalted()) {
            const saturn = document.querySelector(".sky");
            saturn?.getAnimations().forEach((animation) => animation.finish());
        }
    };

    const nearWatcher = new IntersectionObserver(
        (entries) => entries.forEach(noteNear), { rootMargin: "25%" },
    );

    const coverWatcher = new IntersectionObserver(
        (entries) => entries.forEach(noteCover), { threshold: [0.9, 0.995, 1] },
    );

    for (const film of films) {
        nearWatcher.observe(film);

        if (!film.classList.contains("globe")) {
            coverWatcher.observe(film);
        }
    }

    narrow.addEventListener("change", changeSources);
    document.addEventListener("motionchange", updateMotion);
})();
