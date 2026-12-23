/* Switches the boards of the cluster and shows who takes over, from recorded runs. */

(() => {
    const SWITCHED_AT = 3000;
    const WORK = ["drives the motor", "runs the camera", "draws the map"];
    const LONE_BOARD =
        "The motor stops. Only one board is left, and it can't know whether another one still " +
        "drives it.";

    const cluster = document.querySelector(".cluster");
    const records = JSON.parse(cluster.querySelector("script").textContent);
    const boards = [...cluster.querySelectorAll(".board")];
    const news = cluster.querySelector(".news");

    /* Sets of boards are numbers with one bit for each board. */
    const state = { running: 0b111, holders: [0b001, 0b010, 0b100], timers: [] };

    const hasBoard = (set, place) => Boolean((set >> place) & 1);

    const addLoads = (items) => items
        .filter((item) => item.classList.contains("on"))
        .reduce((sum, item) => sum + Number(item.style.getPropertyValue("--load")), 0);

    const showDuty = (duty, holders) => {
        state.holders[duty] = holders;

        for (const [place, board] of boards.entries()) {
            const items = [...board.querySelectorAll("li")];
            items[duty].classList.toggle("on", hasBoard(holders, place));

            const load = `busy ${addLoads(items)} % of the time`;
            const isOn = hasBoard(state.running, place);
            board.querySelector(".load").textContent = isOn ? load : "no power";
        }
    };

    const addNews = (text, milliseconds) => {
        const line = document.createElement("li");

        if (milliseconds) {
            const moment = document.createElement("b");

            moment.textContent = `after ${milliseconds} ms`;
            line.append(moment, " ");
        }

        line.append(text);
        news.append(line);
    };

    const isAlone = () => boards.filter((_, place) => hasBoard(state.running, place)).length === 1;

    const tellChange = ({ duty, holders, milliseconds }, before) => {
        const place = Math.log2(holders);
        const isTaken = Number.isInteger(place) && holders !== before[duty];
        const isMotorLost = duty === 0 && holders === 0 && isAlone();

        if (isTaken) {
            addNews(`Board ${place} ${WORK[duty]} now.`, milliseconds);
        } else if (isMotorLost) {
            addNews(LONE_BOARD, milliseconds);
        }
    };

    const planChange = (change, before) => {
        const makeChange = () => {
            showDuty(change.duty, change.holders);

            if (state.running) {
                tellChange(change, before);
            }
        };

        state.timers.push(setTimeout(makeChange, change.milliseconds));
    };

    const playRecord = (record) => {
        const before = [...state.holders];

        for (const [time, duty, holders] of record.changes) {
            if (time < SWITCHED_AT) {
                showDuty(duty, holders);
                before[duty] = holders;
            } else {
                planChange({ duty, holders, milliseconds: time - SWITCHED_AT }, before);
            }
        }
    };

    const showPower = (place) => {
        const isOn = hasBoard(state.running, place);
        const button = boards[place].querySelector("button");

        boards[place].classList.toggle("dark", !isOn);
        button.textContent = `Switch board ${place} ${isOn ? "off" : "on"}`;

        news.textContent = "";
        addNews(isOn ? `Board ${place} has power again.` : `Board ${place} lost its power.`);

        if (!state.running) {
            addNews("Every board is off, so nothing runs.");
        }
    };

    const switchBoard = (place) => {
        const record = records.find(
            ({ before, board }) => before === state.running && board === place,
        );

        state.timers.forEach(clearTimeout);
        state.timers = [];
        state.running ^= 1 << place;

        showPower(place);
        playRecord(record);
    };

    for (const [place, board] of boards.entries()) {
        const button = board.querySelector("button");

        button.hidden = false;
        button.addEventListener("click", () => switchBoard(place));
    }
})();
