/* Rates the rows of the search index against what somebody types. */

const searchIndex = (() => {
    const KIND_POINTS = { page: 5, section: 2, module: 3, call: 0, error: 0 };
    const NAME_POINTS = 20;
    const MOST_HITS = 30;
    const FILLERS = new Set("a an and do does how i in is of on the to what where with".split(" "));
    let rows = [];

    /* Words stand between spaces, so " str" finds the start of a word and " str " all of it. */
    const spreadWords = (text) => {
        const plain = text.toLowerCase().replace(/[\s(),;"'“”‘’`{}[\]]+/g, " ");

        return ` ${plain} `.replace(/[.:]+(?= )/g, "");
    };

    const readRow = ([kind, page, title, link, text, otherWords]) => ({
        kind,
        page,
        title,
        link,
        text,
        titleWords: spreadWords(`${title} ${title.replaceAll("::", " ")}`),
        otherWords: spreadWords(otherWords),
        pageWords: spreadWords(page),
        textWords: spreadWords(text),
    });

    const rateWord = (row, word) => {
        const whole = ` ${word} `;
        const start = ` ${word}`;

        const points = [
            [14, row.otherWords.includes(whole)],
            [12, row.titleWords.includes(whole)],
            [8, row.titleWords.includes(start)],
            [6, row.pageWords.includes(start)],
            [4, row.otherWords.includes(start)],
            [2, row.textWords.includes(whole)],
            [1, row.textWords.includes(start)],
        ];

        return points.find(([, isFound]) => isFound)?.[0] ?? 0;
    };

    const rateRow = (row, words, query) => {
        const points = words.map((word) => rateWord(row, word));

        if (points.includes(0)) {
            return 0;
        }

        const isName = row.title.toLowerCase() === query;
        const extra = KIND_POINTS[row.kind] + (isName ? NAME_POINTS : 0);

        return points.reduce((sum, point) => sum + point, extra);
    };

    const pickWords = (query) => {
        const words = spreadWords(query).split(" ").filter(Boolean);
        const telling = words.filter((word) => !FILLERS.has(word));

        return telling.length ? telling : words;
    };

    const findRows = (query, words) => rows
        .map((row) => [rateRow(row, words, query.toLowerCase()), row])
        .filter(([points]) => points > 0)
        .sort(([first], [second]) => second - first)
        .slice(0, MOST_HITS)
        .map(([, row]) => row);

    const loadRows = (address, onLoad) => {
        const script = document.createElement("script");

        script.src = address;
        script.onload = () => {
            rows = window.VES_INDEX.map(readRow);
            onLoad();
        };

        document.head.append(script);
    };

    return { loadRows, pickWords, findRows, isLoaded: () => rows.length > 0 };
})();
