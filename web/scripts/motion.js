(function () {
    var button = document.querySelector('.halt');
    function isMotionReduced() {
        return matchMedia('(prefers-reduced-motion: reduce)').matches;
    };
    function isMotionHalted() {
        return document.documentElement.classList.contains('halted');
    };
    function setMotion(isHalted) {
        document.documentElement.classList.toggle('halted', isHalted);
        button.textContent = isHalted ? 'Start the motion' : 'Stop the motion';
        return document.dispatchEvent(new Event('motionchange'));
    };
    function switchMotion() {
        var isHalted = !isMotionHalted();
        localStorage.setItem('halted', isHalted ? 'yes' : '');
        return setMotion(isHalted);
    };
    function restoreMotion() {
        return setMotion(localStorage.getItem('halted') === 'yes');
    };
    window.isMotionReduced = isMotionReduced;
    window.isMotionHalted = isMotionHalted;
    if (button && !isMotionReduced()) {
        button.hidden = false;
        button.addEventListener('click', switchMotion);
        return window.addEventListener('DOMContentLoaded', restoreMotion);
    };
})();
