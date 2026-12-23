/* The list of every benchmark result, with its filters and its order. */

(() => {
    const ROWS_AT_FIRST = 60;
    const ROWS_PER_CLICK = 200;
    const COLUMNS = ["Program", "Platform", "Language", "Build", "Size", "Work", "Vs the best"];

    const results = window.VES_RESULTS;
    const body = document.querySelector("#index tbody");
    const counter = document.getElementById("count");
    const moreButton = document.getElementById("more");
    const search = document.getElementById("search");
    const headButtons = [...document.querySelectorAll("#index th button")];
    const filters = {
        program: document.getElementById("program"),
        platform: document.getElementById("platform"),
        language: document.getElementById("language"),
    };

    const state = { shown: ROWS_AT_FIRST, sortKey: "program", isRising: true };

    const readRow = ([programPlace, platformPlace, kindPlace, bytes, work, timesBest]) => {
        const [program, programTitle] = results.jobs[programPlace];
        const [platform, platformTitle] = results.platforms[platformPlace];
        const [language, build] = results.kinds[kindPlace];
        const words = [program, programTitle, platform, platformTitle, language, build];

        return {
            program,
            programTitle,
            platform,
            platformTitle,
            language,
            build,
            bytes,
            work,
            timesBest,
            isInCycles: results.cycles.includes(platformPlace),
            order: programPlace * 100 + platformPlace,
            text: words.join(" ").toLowerCase(),
        };
    };

    const rows = results.rows.map(readRow);

    const fillFilter = (filter, options) => {
        for (const [value, text] of options) {
            filter.append(new Option(text, value));
        }
    };

    const matchesFilters = (row, words) => {
        const isPicked = Object.entries(filters).every(
            ([key, filter]) => !filter.value || row[key] === filter.value,
        );

        return isPicked && words.every((word) => row.text.includes(word));
    };

    const readSortValue = (row) => {
        const values = {
            program: row.order,
            platform: row.platformTitle,
            language: row.language + row.build,
            bytes: row.bytes,
            work: row.work || Infinity,
            times: row.timesBest || Infinity,
        };

        return values[state.sortKey];
    };

    const compareTies = (first, second) => {
        const vesFirst = Number(second.language === "Ves") - Number(first.language === "Ves");

        return first.order - second.order || vesFirst || first.work - second.work;
    };

    const compareRows = (first, second) => {
        const firstValue = readSortValue(first);
        const secondValue = readSortValue(second);
        const direction = state.isRising ? 1 : -1;

        if (firstValue === secondValue) {
            return compareTies(first, second);
        }

        return firstValue < secondValue ? -direction : direction;
    };

    const formatWork = (row) => {
        const unit = row.isInCycles ? "cycles" : "instr.";

        return row.work ? `${row.work.toLocaleString("en")} ${unit}` : "";
    };

    const formatTimes = ({ timesBest }) => {
        const digits = timesBest < 10 ? 2 : 0;

        return timesBest ? `${timesBest.toFixed(digits)}×` : "";
    };

    const makeProgramLink = (row) => {
        const link = document.createElement("a");

        link.href = `results/${row.program}.html`;
        link.textContent = row.programTitle;

        return link;
    };

    const makeTableRow = (row) => {
        const line = document.createElement("tr");
        const contents = [
            [makeProgramLink(row), ""],
            [row.platformTitle, ""],
            [row.language, ""],
            [row.build, "mode"],
            [`${row.bytes.toLocaleString("en")} bytes`, "num"],
            [formatWork(row), "num"],
            [formatTimes(row), "num"],
        ];

        for (const [place, [content, kind]] of contents.entries()) {
            const cell = line.insertCell();

            cell.dataset.in = COLUMNS[place];
            cell.className = kind;
            cell.append(content);
        }

        line.classList.toggle("ves", row.language === "Ves");

        return line;
    };

    const markSortedColumn = () => {
        for (const button of headButtons) {
            const isSorted = button.dataset.key === state.sortKey;
            const direction = state.isRising ? "ascending" : "descending";

            button.parentNode.setAttribute("aria-sort", isSorted ? direction : "none");
        }
    };

    const showRows = () => {
        const words = search.value.toLowerCase().split(/\s+/).filter(Boolean);
        const hits = rows.filter((row) => matchesFilters(row, words)).sort(compareRows);
        const noun = hits.length === 1 ? "result" : "results";

        body.replaceChildren(...hits.slice(0, state.shown).map(makeTableRow));
        counter.textContent = `${hits.length.toLocaleString("en")} ${noun}`;
        moreButton.hidden = hits.length <= state.shown;

        markSortedColumn();
    };

    const saveFilters = () => {
        const query = new URLSearchParams();

        if (search.value) {
            query.set("q", search.value);
        }

        for (const [key, filter] of Object.entries(filters)) {
            if (filter.value) {
                query.set(key, filter.value);
            }
        }

        const text = query.toString();
        history.replaceState(null, "", location.pathname + (text ? `?${text}` : ""));
    };

    const restoreFilters = () => {
        const query = new URLSearchParams(location.search);

        search.value = query.get("q") ?? "";

        for (const [key, filter] of Object.entries(filters)) {
            filter.value = query.get(key) ?? "";
        }
    };

    const applyFilters = () => {
        state.shown = ROWS_AT_FIRST;

        showRows();
        saveFilters();
    };

    const sortBy = (key) => {
        state.isRising = state.sortKey === key ? !state.isRising : true;
        state.sortKey = key;

        showRows();
    };

    const showMore = () => {
        state.shown += ROWS_PER_CLICK;

        showRows();
    };

    const languages = [...new Set(results.kinds.map(([language]) => language))];

    fillFilter(filters.program, results.jobs);
    fillFilter(filters.platform, results.platforms);
    fillFilter(filters.language, languages.map((language) => [language, language]));
    restoreFilters();

    search.addEventListener("input", applyFilters);
    moreButton.addEventListener("click", showMore);

    for (const filter of Object.values(filters)) {
        filter.addEventListener("change", applyFilters);
    }

    for (const button of headButtons) {
        button.addEventListener("click", () => sortBy(button.dataset.key));
    }

    showRows();
})();
