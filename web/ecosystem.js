const cluster = document.querySelector(".cluster");
const records = JSON.parse(cluster.querySelector("script").textContent);
const boards = [...cluster.querySelectorAll(".board")];
const news = cluster.querySelector(".news");
const work = ["drives the motor", "runs the camera", "draws the map"];
const switched = 3000;
let running = 7;
let waiting = [];
const has = [1, 2, 4];

function show(duty, holders) {
    has[duty] = holders;
    boards.forEach((board, place) => {
        const items = [...board.querySelectorAll("li")];
        items[duty].classList.toggle("on", Boolean((holders >> place) & 1));
        const load = items
            .filter((item) => item.classList.contains("on"))
            .reduce((sum, item) => sum + Number(item.style.getPropertyValue("--load")), 0);
        const isOn = Boolean((running >> place) & 1);
        board.querySelector(".load").textContent = isOn ? `busy ${load} % of the time` : "no power";
    });
}

function say(text, time) {
    const line = document.createElement("li");

    if (time) {
        const after = document.createElement("b");
        after.textContent = `after ${time} ms`;
        line.append(after, " ");
    }

    line.append(text);
    news.append(line);
}

function tell(duty, holders, time, before) {
    const place = Math.log2(holders);

    if (Number.isInteger(place) && holders !== before[duty]) {
        say(`Board ${place} ${work[duty]} now.`, time - switched);
    } else if (holders === 0 && duty === 0 && before[0] !== 0) {
        say(
            "The motor stops. Only one board is left, and it can't know whether another one " +
                "still drives it.",
            time - switched,
        );
    }
}

function flip(place) {
    const record = records.find((one) => one.before === running && one.board === place);
    const before = [...has];
    waiting.forEach(clearTimeout);
    waiting = [];
    running ^= 1 << place;
    const isOn = Boolean((running >> place) & 1);
    boards[place].classList.toggle("dark", !isOn);
    const button = boards[place].querySelector("button");
    button.textContent = `Switch board ${place} ${isOn ? "off" : "on"}`;
    news.textContent = "";
    say(isOn ? `Board ${place} has power again.` : `Board ${place} lost its power.`);

    if (!running) {
        say("Every board is off, so nothing runs.");
    }

    for (const [time, duty, holders] of record.changes) {
        if (time < switched) {
            show(duty, holders);
            before[duty] = holders;
        } else {
            const step = () => {
                show(duty, holders);

                if (running) {
                    tell(duty, holders, time, before);
                }
            };
            waiting.push(setTimeout(step, time - switched));
        }
    }
}

boards.forEach((board, place) => {
    const button = board.querySelector("button");
    button.hidden = false;
    button.addEventListener("click", () => flip(place));
});
