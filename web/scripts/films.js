(function () {
    var narrow = matchMedia('(max-width: 800px)');
    var nearVideos = new Set();
    var coveringFilms = new Set();
    function pickSource(video) {
        return narrow.matches ? video.dataset.tall : video.dataset.wide;
    };
    function loadVideo(video) {
        video.src = pickSource(video);
        return video.addEventListener('playing', function () {
            return video.classList.add('on');
        }, { once : true });
    };
    /** A browser that saves power may refuse, and the still picture stays. */
    function playVideo(video) {
        return video.play()['catch'](function () {
            return null;
        });
    };
    function updateVideo(video) {
        return nearVideos.has(video) && !isMotionReduced() && !isMotionHalted() ? playVideo(video) : video.pause();
    };
    function updateNearVideo(video, isNear) {
        if (isNear) {
            nearVideos.add(video);
        } else {
            nearVideos['delete'](video);
        };
        if (isNear && !video.src && !isMotionReduced()) {
            loadVideo(video);
        };
        return updateVideo(video);
    };
    function noteNear(entry) {
        var video = entry.target.querySelector('video');
        return video ? updateNearVideo(video, entry.isIntersecting) : null;
    };
    function noteCover(entry) {
        if (entry.intersectionRatio > 0.99) {
            coveringFilms.add(entry.target);
        } else {
            coveringFilms['delete'](entry.target);
        };
        return document.body.classList.toggle('covered', coveringFilms.size > 0);
    };
    function listLoadedVideos() {
        return Array.from(document.querySelectorAll('.film video[src]'));
    };
    function changeSources() {
        return listLoadedVideos().forEach(function (video) {
            video.src = pickSource(video);
            return updateVideo(video);
        });
    };
    function finishSaturn() {
        var saturn = document.querySelector('.sky');
        return saturn ? saturn.getAnimations().forEach(function (animation) {
            return animation.finish();
        }) : null;
    };
    function updateMotion() {
        listLoadedVideos().forEach(function (video) {
            return updateVideo(video);
        });
        return isMotionHalted() ? finishSaturn() : null;
    };
    var nearWatcher = new IntersectionObserver(function (entries) {
        return entries.forEach(noteNear);
    }, { rootMargin : '25%' });
    var coverWatcher = new IntersectionObserver(function (entries) {
        return entries.forEach(noteCover);
    }, { threshold : [0.9, 0.995, 1] });
    Array.from(document.querySelectorAll('.film')).forEach(function (film) {
        nearWatcher.observe(film);
        return !film.classList.contains('globe') ? coverWatcher.observe(film) : null;
    });
    narrow.addEventListener('change', changeSources);
    return document.addEventListener('motionchange', updateMotion);
})();
