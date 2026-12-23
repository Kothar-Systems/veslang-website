const cluster = document.querySelector(".cluster");
const records = JSON.parse(cluster.querySelector("script").textContent);
const boards = [...cluster.querySelectorAll(".board")];
const news = cluster.querySelector(".news");
const names = ["motor", "camera", "map"];
const switched = 3000;
let running = 7;
let waiting = [];
const has = [1, 2, 4];

function show(duty, holders) {
    has[duty] = holders;
    boards.forEach((board, place) => {
        const items = [...board.querySelectorAll("li")].reverse();
        items[duty].classList.toggle("on", Boolean((holders >> place) & 1));
        const load = items
            .filter((item) => item.classList.contains("on"))
            .reduce((sum, item) => sum + Number(item.style.getPropertyValue("--load")), 0);
        board.querySelector(".load span").textContent = load;
    });
}

function tell(duty, holders, time) {
    const place = Math.log2(holders);
    if (Number.isInteger(place)) {
        const rests = has[0] === 0 ? " The motor rests, because one board is no majority." : "";
        const after = `${time - switched} ms`;
        news.textContent = `Board ${place} has the ${names[duty]} after ${after}.${rests}`;
    } else if (holders === 0 && duty === 0 && time > switched) {
        news.textContent = "The motor rests, because one board is no majority.";
    }
}

function flip(place) {
    const record = records.find((one) => one.before === running && one.board === place);
    waiting.forEach(clearTimeout);
    waiting = [];
    running ^= 1 << place;
    const isOn = Boolean((running >> place) & 1);
    boards[place].classList.toggle("dark", !isOn);
    boards[place].querySelector("button").textContent = isOn ? "Cut the power" : "Switch it on";
    news.textContent = running ? "" : "Every board is off.";
    for (const [time, duty, holders] of record.changes) {
        if (time < switched) {
            show(duty, holders);
        } else {
            const step = () => {
                show(duty, holders);
                if (running) {
                    tell(duty, holders, time);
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
