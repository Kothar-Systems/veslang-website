(function () {
    var switchedAt = 3000;
    var work = ['drives the motor', 'runs the camera', 'draws the map'];
    var loneBoard = 'The motor stops. Only one board is left, and it can\'t know whether another one still ' + 'drives it.';
    var cluster = document.querySelector('.cluster');
    var records = JSON.parse(cluster.querySelector('script').textContent);
    var boards = Array.from(cluster.querySelectorAll('.board'));
    var news = cluster.querySelector('.news');
    var state = { running : 7,
                  holders : [1, 2, 4],
                  timers : []
                };
    function hasBoard(set, place) {
        return (set & Math.pow(2, place)) !== 0;
    };
    function readLoad(item) {
        return Number(item.style.getPropertyValue('--load'));
    };
    function addLoads(items) {
        return items.filter(function (item) {
            return item.classList.contains('on');
        }).reduce(function (sum, item) {
            return sum + readLoad(item);
        }, 0);
    };
    function describeLoad(place, items) {
        return hasBoard(state.running, place) ? 'busy ' + addLoads(items) + ' % of the time' : 'no power';
    };
    function showDuty(duty, holders) {
        state.holders[duty] = holders;
        return boards.forEach(function (board, place) {
            var items = Array.from(board.querySelectorAll('li'));
            items[duty].classList.toggle('on', hasBoard(holders, place));
            return board.querySelector('.load').textContent = describeLoad(place, items);
        });
    };
    function makeMoment(milliseconds) {
        var moment = document.createElement('b');
        moment.textContent = 'after ' + milliseconds + ' ms';
        return moment;
    };
    function addNews(text, milliseconds) {
        var line = document.createElement('li');
        if (milliseconds) {
            line.append(makeMoment(milliseconds), ' ');
        };
        line.append(text);
        return news.append(line);
    };
    function isAlone() {
        return boards.filter(function (board, place) {
            return hasBoard(state.running, place);
        }).length === 1;
    };
    /** A duty has one holder when the set is a power of two. */
    function tellChange(duty, holders, milliseconds, before) {
        var place = Math.log2(holders);
        var isTaken = Number.isInteger(place) && holders !== before[duty];
        var isMotorLost = duty === 0 && holders === 0 && isAlone();
        if (isTaken) {
            return addNews('Board ' + place + ' ' + work[duty] + ' now.', milliseconds);
        } else if (isMotorLost) {
            return addNews(loneBoard, milliseconds);
        };
    };
    function planChange(duty, holders, milliseconds, before) {
        function makeChange() {
            showDuty(duty, holders);
            return state.running ? tellChange(duty, holders, milliseconds, before) : null;
        };
        return state.timers.push(setTimeout(makeChange, milliseconds));
    };
    function playRecord(record) {
        var before = state.holders.slice();
        return record.changes.forEach(function (change) {
            var time = change[0];
            var duty = change[1];
            var holders = change[2];
            if (time < switchedAt) {
                showDuty(duty, holders);
                return before[duty] = holders;
            } else {
                return planChange(duty, holders, time - switchedAt, before);
            };
        });
    };
    function showPower(place) {
        var isOn = hasBoard(state.running, place);
        var board = boards[place];
        var action = isOn ? 'off' : 'on';
        var event = isOn ? ' has power again.' : ' lost its power.';
        board.classList.toggle('dark', !isOn);
        board.querySelector('button').textContent = 'Switch board ' + place + ' ' + action;
        news.textContent = '';
        addNews('Board ' + place + event);
        return !state.running ? addNews('Every board is off, so nothing runs.') : null;
    };
    function findRecord(place) {
        return records.find(function (record) {
            return record.before === state.running && record.board === place;
        });
    };
    function switchBoard(place) {
        var record = findRecord(place);
        state.timers.forEach(function (timer) {
            return clearTimeout(timer);
        });
        state.timers = [];
        state.running ^= Math.pow(2, place);
        showPower(place);
        return playRecord(record);
    };
    return boards.forEach(function (board, place) {
        var button = board.querySelector('button');
        button.hidden = false;
        return button.addEventListener('click', function () {
            return switchBoard(place);
        });
    });
})();
