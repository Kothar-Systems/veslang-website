const cluster = document.querySelector(".cluster");
const records = JSON.parse(cluster.querySelector("script").textContent);
const boards = [...cluster.querySelectorAll(".board")];
const news = cluster.querySelector(".news");
const names = ["motor", "camera", "map"];
const switched = 3000;
let running = 7;
let waiting = [];

function show(duty, holders) {
    boards.forEach((board, place) => {
        const items = [...board.querySelectorAll("li")].reverse();
        items[duty].classList.toggle("on", Boolean((holders >> place) & 1));
        const load = items
            .filter((item) => item.classList.contains("on"))
            .reduce((sum, item) => sum + Number(item.style.getPropertyValue("--load")), 0);
        board.querySelector(".load span").textContent = load;
    });
}

function tell(record, duty, holders, time) {
    const after = `${time - switched} ms`;
    const place = Math.log2(holders);
    if (holders === 0 && time > switched) {
        news.textContent = `The ${names[duty]} rests after ${after}. One board is no majority.`;
    } else if (Number.isInteger(place)) {
        news.textContent = `Board ${place} has the ${names[duty]} after ${after}.`;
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
                    tell(record, duty, holders, time);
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
