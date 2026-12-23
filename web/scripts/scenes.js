(function () {
    var scenes = Array.from(document.querySelectorAll('.scene'));
    var header = document.querySelector('.page-index .top');
    var credit = document.querySelector('.hero > .by');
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
    function darkenScene(entry) {
        var isAbove = findTop(entry.target) < 0;
        var scene = entry.target.closest('.scene');
        return scene.classList.toggle('deep', entry.isIntersecting || isAbove);
    };
    function showProof(entry) {
        if (entry.isIntersecting) {
            entry.target.classList.add('seen');
            return proofWatcher.unobserve(entry.target);
        };
    };
    function noteScenes(entries) {
        entries.forEach(function (entry) {
            return darkenScene(entry);
        });
        return updateHeader();
    };
    var sceneWatcher = new IntersectionObserver(noteScenes, { rootMargin : '0px 0px 2% 0px' });
    var proofWatcher = new IntersectionObserver(function (entries) {
        return entries.forEach(showProof);
    }, { rootMargin : '0px 0px -22% 0px' });
    document.documentElement.classList.add('moves');
    Array.from(document.querySelectorAll('.scene .proof')).forEach(function (proof) {
        return sceneWatcher.observe(proof);
    });
    Array.from(document.querySelectorAll('.proof')).forEach(function (proof) {
        return proofWatcher.observe(proof);
    });
    return window.addEventListener('scroll', updateHeader, { passive : true });
})();
