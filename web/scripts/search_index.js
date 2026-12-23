(function () {
    var kindPoints = { page : 5,
                       section : 2,
                       module : 3,
                       call : 0,
                       error : 0
                     };
    var namePoints = 20;
    var mostHits = 30;
    var fillers = new Set('a an and do does how i in is of on the to what where with'.split(' '));
    var rows = [];
    /** Words stand between spaces, so " str" finds the start of a word and " str " all of it. */
    function spreadWords(text) {
        var plain = text.toLowerCase().replace(/[\s(),;"'“”‘’`{}[\]]+/g, ' ');
        return (' ' + plain + ' ').replace(/[.:]+(?= )/g, '');
    };
    function readRow(values) {
        var kind = values[0];
        var page = values[1];
        var title = values[2];
        var link = values[3];
        var text = values[4];
        var otherWords = values[5];
        return { kind : kind,
                 page : page,
                 title : title,
                 link : link,
                 text : text,
                 titleWords : spreadWords(title + ' ' + title.replaceAll('::', ' ')),
                 otherWords : spreadWords(otherWords),
                 pageWords : spreadWords(page),
                 textWords : spreadWords(text)
               };
    };
    function rateWord(row, word) {
        var whole = ' ' + word + ' ';
        var start = ' ' + word;
        if (row.otherWords.includes(whole)) {
            return 14;
        } else if (row.titleWords.includes(whole)) {
            return 12;
        } else if (row.titleWords.includes(start)) {
            return 8;
        } else if (row.pageWords.includes(start)) {
            return 6;
        } else if (row.otherWords.includes(start)) {
            return 4;
        } else if (row.textWords.includes(whole)) {
            return 2;
        } else if (row.textWords.includes(start)) {
            return 1;
        } else {
            return 0;
        };
    };
    /** Gives 0 when the row lacks one of the words. */
    function rateRow(row, words, query) {
        var points = words.map(function (word) {
            return rateWord(row, word);
        });
        var isName = row.title.toLowerCase() === query;
        if (points.includes(0)) {
            return 0;
        } else {
            return points.reduce(function (sum, point) {
                return sum + point;
            }, kindPoints[row.kind] + (isName ? namePoints : 0));
        };
    };
    function pickWords(query) {
        var words = spreadWords(query).split(' ').filter(Boolean);
        var tellingWords = words.filter(function (word) {
            return !fillers.has(word);
        });
        return tellingWords.length ? tellingWords : words;
    };
    function findRows(query, words) {
        var name = query.toLowerCase();
        return rows.map(function (row) {
            return { row : row, points : rateRow(row, words, name) };
        }).filter(function (hit) {
            return hit.points > 0;
        }).sort(function (first, second) {
            return second.points - first.points;
        }).slice(0, mostHits).map(function (hit) {
            return hit.row;
        });
    };
    function loadRows(address, onLoad) {
        var script = document.createElement('script');
        script.src = address;
        script.addEventListener('load', function () {
            rows = window.VES_INDEX.map(readRow);
            return onLoad();
        });
        return document.head.append(script);
    };
    function isLoaded() {
        return rows.length > 0;
    };
    var searchIndex = { loadRows : loadRows,
                        pickWords : pickWords,
                        findRows : findRows,
                        isLoaded : isLoaded
                      };
    return window.searchIndex = searchIndex;
})();
