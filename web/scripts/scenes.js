/* Darkens a scene when its code comes up, and gives the menu a ground when text runs under it. */

(() => {
    const scenes = [...document.querySelectorAll(".scene")];
    const header = document.querySelector(".page-index .top");
    const credit = document.querySelector(".hero > .by");

    const isUnderHeader = (scene) => {
        const middle = header.offsetHeight / 2;
        const { top, bottom } = scene.getBoundingClientRect();

        return top < middle && bottom > middle;
    };

    const updateHeader = () => {
        if (!header) {
            return;
        }

        const isOnPicture = scenes.some(
            (scene) => isUnderHeader(scene) && !scene.classList.contains("deep"),
        );

        const isCreditHidden = credit.getBoundingClientRect().top < header.offsetHeight;

        header.classList.toggle("over", scrollY > 80 && !isOnPicture);
        credit.classList.toggle("gone", isCreditHidden);
    };

    const darkenScene = ({ target, isIntersecting }) => {
        const isAbove = target.getBoundingClientRect().top < 0;

        target.closest(".scene").classList.toggle("deep", isIntersecting || isAbove);
    };

    const showProof = ({ target, isIntersecting }) => {
        if (isIntersecting) {
            target.classList.add("seen");
            proofWatcher.unobserve(target);
        }
    };

    const sceneWatcher = new IntersectionObserver((entries) => {
        entries.forEach(darkenScene);
        updateHeader();
    }, { rootMargin: "0px 0px 2% 0px" });

    const proofWatcher = new IntersectionObserver(
        (entries) => entries.forEach(showProof), { rootMargin: "0px 0px -22% 0px" },
    );

    document.documentElement.classList.add("moves");
    document.querySelectorAll(".scene .proof").forEach((proof) => sceneWatcher.observe(proof));
    document.querySelectorAll(".proof").forEach((proof) => proofWatcher.observe(proof));

    addEventListener("scroll", updateHeader, { passive: true });
})();
