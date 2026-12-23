/* The 5,023 stars you can see without a telescope, from the Yale Bright Star Catalogue. */

(() => {
    const canvas = document.getElementById("stars");
    const draw = canvas && canvas.getContext("2d");

    if (!draw) {
        return;
    }

    const still = matchMedia("(prefers-reduced-motion: reduce)");
    const DEGREE = Math.PI / 180;
    const TURN = 0.22 * DEGREE;
    let stars = [];
    let width = 0;
    let height = 0;
    let scale = 1;
    let shift = 0;

    const colour = (index) => {
        const warm = Math.max(0, Math.min(1, (index + 0.2) / 1.8));
        const red = Math.round(198 + 57 * Math.min(1, warm * 1.6));
        const green = Math.round(214 + 14 * (1 - Math.abs(warm - 0.4) * 2));
        const blue = Math.round(255 - 75 * Math.max(0, warm - 0.25));

        return `rgb(${red},${Math.min(255, green)},${blue})`;
    };

    const read = (buffer) => {
        const view = new DataView(buffer);

        for (let at = 0; at < view.byteLength; at += 6) {
            const right = (view.getUint16(at, true) / 65535) * 360 * DEGREE;
            const up = (view.getInt16(at + 2, true) / 32767) * 90 * DEGREE;
            const magnitude = view.getUint8(at + 4) / 30 - 2;
            stars.push({
                x: Math.cos(up) * Math.cos(right),
                y: Math.sin(up),
                z: Math.cos(up) * Math.sin(right),
                size: Math.max(0.8, 3.4 - magnitude * 0.46),
                light: Math.max(0.3, Math.min(1, 1.2 - magnitude * 0.15)),
                colour: colour(view.getUint8(at + 5) / 80 - 0.5),
            });
        }
    };

    const fit = () => {
        const dots = Math.min(devicePixelRatio || 1, 2);
        width = canvas.clientWidth;
        height = canvas.clientHeight;
        canvas.width = Math.round(width * dots);
        canvas.height = Math.round(height * dots);
        draw.setTransform(dots, 0, 0, dots, 0, 0);
        scale = Math.max(width, height) * 0.62;
    };

    /* Where Saturn and its rings sit in the wide and the tall picture, as shares of its size. */
    const sky = document.querySelector(".sky");
    const narrow = matchMedia("(max-width: 800px)");
    const WIDE = [[0.626, 0.434, 0.142, 0.227], [0.626, 0.421, 0.326, 0.152]];
    const TALL = [[0.524, 0.408, 0.2, 0.148], [0.524, 0.396, 0.464, 0.106]];

    const planet = () => {
        const box = sky ? sky.getBoundingClientRect() : { bottom: 0 };

        if (box.bottom < 0) {
            return [];
        }

        return (narrow.matches ? TALL : WIDE).map(([left, top, wide, tall]) => ({
            left: box.left + left * box.width,
            top: box.top + top * box.height,
            wide: wide * box.width,
            tall: tall * box.height,
        }));
    };

    /* The sky turns about its pole. The camera leans 20 degrees and starts on Orion. */
    const paint = (seconds) => {
        const turn = 84 * DEGREE - seconds * TURN;
        const lean = -20 * DEGREE + shift;
        const [turnCosine, turnSine] = [Math.cos(turn), Math.sin(turn)];
        const [leanCosine, leanSine] = [Math.cos(lean), Math.sin(lean)];
        const hidden = planet();
        const isBehind = (left, top) =>
            hidden.some(
                (one) =>
                    ((left - one.left) / one.wide) ** 2 + ((top - one.top) / one.tall) ** 2 < 1,
            );

        draw.clearRect(0, 0, width, height);

        for (const star of stars) {
            const across = star.z * turnCosine - star.x * turnSine;
            const deep = star.x * turnCosine + star.z * turnSine;
            const tall = star.y * leanCosine - deep * leanSine;
            const away = deep * leanCosine + star.y * leanSine;

            if (away < 0.3) {
                continue;
            }

            const left = width / 2 - (across / away) * scale;
            const top = height / 2 - (tall / away) * scale;
            const isOutside = left < -4 || top < -4 || left > width + 4 || top > height + 4;

            if (isOutside || isBehind(left, top)) {
                continue;
            }

            draw.globalAlpha = star.light;
            draw.fillStyle = star.colour;
            draw.beginPath();
            draw.arc(left, top, star.size / 2, 0, 7);
            draw.fill();
        }
    };

    const halted = () => document.documentElement.classList.contains("halted");
    let last = 0;
    const tick = (now) => {
        if (now - last > 30 && !document.body.classList.contains("covered") && !halted()) {
            last = now;
            shift = -(scrollY / height) * 1.4 * DEGREE;
            paint(now / 1000);
        }

        requestAnimationFrame(tick);
    };

    addEventListener("resize", () => {
        fit();
        paint(performance.now() / 1000);
    });

    fetch(canvas.dataset.src)
        .then((answer) => answer.arrayBuffer())
        .then((buffer) => {
            read(buffer);
            fit();
            paint(0);
            canvas.classList.add("ready");

            if (!still.matches) {
                requestAnimationFrame(tick);
            }
        });
})();
