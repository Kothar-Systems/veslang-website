(function () {
    var rowsAtFirst = 60;
    var rowsPerClick = 200;
    var columns = ['Program', 'Platform', 'Language', 'Build', 'Size', 'Instructions', 'Beside the best'];
    var filterNames = ['program', 'platform'];
    var results = window.VES_RESULTS;
    var body = document.querySelector('#index tbody');
    var counter = document.getElementById('count');
    var moreButton = document.getElementById('more');
    var search = document.getElementById('search');
    var languageBoxes = Array.from(Array.from(document.querySelectorAll('#languages input')));
    var headButtons = Array.from(document.querySelectorAll('#index th button'));
    var state = { shown : rowsAtFirst,
                  sortKey : 'program',
                  isRising : true
                };
    function readRow(values) {
        var programPlace = values[0];
        var platformPlace = values[1];
        var kindPlace = values[2];
        var bytes = values[3];
        var work = values[4];
        var timesBest = values[5];
        var job = results.jobs[programPlace];
        var platform = results.platforms[platformPlace];
        var kind = results.kinds[kindPlace];
        var words = job.concat(platform, kind);
        return { program : job[0],
                 programTitle : job[1],
                 platform : platform[0],
                 platformTitle : platform[1],
                 language : kind[0],
                 build : kind[1],
                 bytes : bytes,
                 work : work,
                 timesBest : timesBest,
                 order : programPlace * 100 + platformPlace,
                 text : words.join(' ').toLowerCase()
               };
    };
    var rows = results.rows.map(readRow);
    function fillFilter(name, options) {
        return options.forEach(function (option) {
            var value = option[0];
            var text = option[1];
            return document.getElementById(name).append(new Option(text, value));
        });
    };
    function isPicked(row, name) {
        var wanted = document.getElementById(name).value;
        return !wanted || row[name] === wanted;
    };
    function listPickedLanguages() {
        return languageBoxes.filter(function (box) {
            return box.checked;
        }).map(function (box) {
            return box.value;
        });
    };
    /** No language picked means all of them. */
    function hasPickedLanguage(row, languages) {
        return languages.length === 0 || languages.includes(row.language);
    };
    function matchesFilters(row, words, languages) {
        return hasPickedLanguage(row, languages) && filterNames.every(function (name) {
            return isPicked(row, name);
        }) && words.every(function (word) {
            return row.text.includes(word);
        });
    };
    function readSortValue(row) {
        switch (state.sortKey) {
        case 'program':
            return row.order;
        case 'platform':
            return row.platformTitle;
        case 'language':
            return row.language + row.build;
        case 'bytes':
            return row.bytes;
        case 'work':
            return row.work || Infinity;
        case 'times':
            return row.timesBest || Infinity;
        };
    };
    function isVes(row) {
        return row.language === 'Ves';
    };
    function compareTies(first, second) {
        return first.order - second.order || Number(isVes(second)) - Number(isVes(first)) || first.work - second.work;
    };
    function compareRows(first, second) {
        var firstValue = readSortValue(first);
        var secondValue = readSortValue(second);
        var direction = state.isRising ? 1 : -1;
        if (firstValue === secondValue) {
            return compareTies(first, second);
        } else if (firstValue < secondValue) {
            return -direction;
        } else {
            return direction;
        };
    };
    function formatNumber(number) {
        return number.toLocaleString('en');
    };
    function formatWork(row) {
        return row.work ? formatNumber(row.work) : '';
    };
    function formatTimes(row) {
        var times = row.timesBest;
        if (!times) {
            return '';
        } else if (times === 1) {
            return 'fewest';
        } else {
            return formatNumber(Math.round((times - 1) * 100)) + ' % more';
        };
    };
    function makeProgramLink(row) {
        var link = document.createElement('a');
        link.href = 'results/' + row.program + '.html';
        link.textContent = row.programTitle;
        return link;
    };
    /** Pairs of what a cell holds and its class. */
    function listCells(row) {
        return [[makeProgramLink(row), ''], [row.platformTitle, ''], [row.language, ''], [row.build, 'mode'], [formatNumber(row.bytes) + ' bytes', 'num'], [formatWork(row), 'num'], [formatTimes(row), 'num']];
    };
    function makeTableRow(row) {
        var line = document.createElement('tr');
        listCells(row).forEach(function (contents, place) {
            var cell = line.insertCell();
            cell.dataset['in'] = columns[place];
            cell.className = contents[1];
            return cell.append(contents[0]);
        });
        line.classList.toggle('ves', isVes(row));
        return line;
    };
    function nameOrder(button) {
        if (button.dataset.key !== state.sortKey) {
            return 'none';
        } else if (state.isRising) {
            return 'ascending';
        } else {
            return 'descending';
        };
    };
    function markSortedColumn() {
        return headButtons.forEach(function (button) {
            return button.parentNode.setAttribute('aria-sort', nameOrder(button));
        });
    };
    function readSearchWords() {
        return search.value.toLowerCase().split(/\s+/).filter(Boolean);
    };
    function findHits() {
        var words = readSearchWords();
        var languages = listPickedLanguages();
        return rows.filter(function (row) {
            return matchesFilters(row, words, languages);
        }).sort(compareRows);
    };
    function showRows() {
        var hits = findHits();
        var page = document.createDocumentFragment();
        hits.slice(0, state.shown).forEach(function (row) {
            return page.append(makeTableRow(row));
        });
        body.replaceChildren(page);
        counter.textContent = formatNumber(hits.length) + (hits.length === 1 ? ' result' : ' results');
        moreButton.hidden = hits.length <= state.shown;
        return markSortedColumn();
    };
    function saveFilters() {
        var query = new URLSearchParams();
        if (search.value) {
            query.set('q', search.value);
        };
        filterNames.forEach(function (name) {
            var wanted = document.getElementById(name).value;
            return wanted ? query.set(name, wanted) : null;
        });
        listPickedLanguages().forEach(function (language) {
            return query.append('language', language);
        });
        var text = query.toString();
        return history.replaceState(null, '', location.pathname + (text ? '?' + text : ''));
    };
    function restoreFilters() {
        var query = new URLSearchParams(location.search);
        search.value = query.get('q') || '';
        filterNames.forEach(function (name) {
            return document.getElementById(name).value = query.get(name) || '';
        });
        var languages = query.getAll('language');
        return languageBoxes.forEach(function (box) {
            return box.checked = languages.includes(box.value);
        });
    };
    function applyFilters() {
        state.shown = rowsAtFirst;
        showRows();
        return saveFilters();
    };
    function sortBy(key) {
        state.isRising = state.sortKey === key ? !state.isRising : true;
        state.sortKey = key;
        return showRows();
    };
    function showMore() {
        state.shown += rowsPerClick;
        return showRows();
    };
    fillFilter('program', results.jobs);
    fillFilter('platform', results.platforms);
    restoreFilters();
    search.addEventListener('input', applyFilters);
    moreButton.addEventListener('click', showMore);
    filterNames.forEach(function (name) {
        return document.getElementById(name).addEventListener('change', applyFilters);
    });
    languageBoxes.forEach(function (box) {
        return box.addEventListener('change', applyFilters);
    });
    headButtons.forEach(function (button) {
        return button.addEventListener('click', function () {
            return sortBy(button.dataset.key);
        });
    });
    return showRows();
})();
