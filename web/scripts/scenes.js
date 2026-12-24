(function () {
    var scenes = Array.from(document.querySelectorAll('.scene'));
    var header = document.querySelector('.page-index .top');
    var credit = document.querySelector('.hero > .by');
    var shareOfWindow = 1.02;
    function findTop(element) {
        return element.getBoundingClientRect().top;
    };
    function isUnderHeader(scene) {
        var middle = header.offsetHeight / 2;
        var box = scene.getBoundingClientRect();
        return box.top < middle && box.bottom > middle;
    };
    function isBrightUnderHeader(scene) {
        return isUnderHeader(scene) && !scene.classList.contains('deep');
    };
    function updateHeader() {
        if (header) {
            var isOnPicture = scenes.some(isBrightUnderHeader);
            var isCreditHidden = findTop(credit) < header.offsetHeight;
            header.classList.toggle('over', scrollY > 80 && !isOnPicture);
            return credit.classList.toggle('gone', isCreditHidden);
        };
    };
    /** Measures on each step, since a jump over the code gives a watcher nothing to report. */
    function darkenScene(scene) {
        var proof = scene.querySelector('.proof');
        return proof ? scene.classList.toggle('deep', findTop(proof) < innerHeight * shareOfWindow) : null;
    };
    function showProof(entry) {
        if (entry.isIntersecting) {
            entry.target.classList.add('seen');
            return proofWatcher.unobserve(entry.target);
        };
    };
    function updateScenes() {
        scenes.forEach(darkenScene);
        return updateHeader();
    };
    var proofWatcher = new IntersectionObserver(function (entries) {
        return entries.forEach(showProof);
    }, { rootMargin : '0px 0px -22% 0px' });
    document.documentElement.classList.add('moves');
    Array.from(document.querySelectorAll('.proof')).forEach(function (proof) {
        return proofWatcher.observe(proof);
    });
    updateScenes();
    window.addEventListener('scroll', updateScenes, { passive : true });
    return window.addEventListener('resize', updateScenes);
})();
