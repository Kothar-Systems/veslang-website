(function () {
    var rowsAtFirst = 60;
    var rowsPerClick = 200;
    var columns = ['Program', 'Platform', 'Language', 'Build', 'Size', 'Work', 'Vs the best'];
    var filterNames = ['program', 'platform', 'language'];
    var results = window.VES_RESULTS;
    var body = document.querySelector('#index tbody');
    var counter = document.getElementById('count');
    var moreButton = document.getElementById('more');
    var search = document.getElementById('search');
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
                 isInCycles : results.cycles.includes(platformPlace),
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
    function matchesFilters(row, words) {
        return filterNames.every(function (name) {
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
        if (row.work) {
            return formatNumber(row.work) + (row.isInCycles ? ' cycles' : ' instr.');
        } else {
            return '';
        };
    };
    function formatTimes(row) {
        var times = row.timesBest;
        if (times) {
            return times.toFixed(times < 10 ? 2 : 0) + '×';
        } else {
            return '';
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
        return rows.filter(function (row) {
            return matchesFilters(row, words);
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
        var text = query.toString();
        return history.replaceState(null, '', location.pathname + (text ? '?' + text : ''));
    };
    function restoreFilters() {
        var query = new URLSearchParams(location.search);
        search.value = query.get('q') || '';
        return filterNames.forEach(function (name) {
            return document.getElementById(name).value = query.get(name) || '';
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
    function listLanguages() {
        var names = results.kinds.map(function (kind) {
            return kind[0];
        });
        return Array.from(new Set(names)).map(function (name) {
            return [name, name];
        });
    };
    fillFilter('program', results.jobs);
    fillFilter('platform', results.platforms);
    fillFilter('language', listLanguages());
    restoreFilters();
    search.addEventListener('input', applyFilters);
    moreButton.addEventListener('click', showMore);
    filterNames.forEach(function (name) {
        return document.getElementById(name).addEventListener('change', applyFilters);
    });
    headButtons.forEach(function (button) {
        return button.addEventListener('click', function () {
            return sortBy(button.dataset.key);
        });
    });
    return showRows();
})();
