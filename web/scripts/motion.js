/* The switch that stops all motion, and what the reader's system asks for. */

const isMotionReduced = () => matchMedia("(prefers-reduced-motion: reduce)").matches;

const isMotionHalted = () => document.documentElement.classList.contains("halted");

(() => {
    const button = document.querySelector(".halt");

    if (!button || isMotionReduced()) {
        return;
    }

    const setMotion = (isHalted) => {
        document.documentElement.classList.toggle("halted", isHalted);
        button.textContent = isHalted ? "Start the motion" : "Stop the motion";

        document.dispatchEvent(new Event("motionchange"));
    };

    const switchMotion = () => {
        const isHalted = !isMotionHalted();

        localStorage.setItem("halted", isHalted ? "yes" : "");
        setMotion(isHalted);
    };

    button.hidden = false;
    button.addEventListener("click", switchMotion);

    addEventListener("DOMContentLoaded", () => {
        setMotion(localStorage.getItem("halted") === "yes");
    });
})();
