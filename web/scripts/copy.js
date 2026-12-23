(function () {
    function readLineText(line) {
        return line.textContent.replace(/\n$/, '');
    };
    function readListing(listing) {
        var lines = Array.from(listing.querySelectorAll(':scope > pre .ln'));
        return lines.map(readLineText).join('\n') + '\n';
    };
    function confirmCopy(button) {
        button.textContent = 'Copied';
        return setTimeout(function () {
            return button.textContent = 'Copy';
        }, 1500);
    };
    function copyListing(button, listing) {
        return navigator.clipboard.writeText(readListing(listing)).then(function () {
            return confirmCopy(button);
        });
    };
    function addButton(listing) {
        var button = document.createElement('button');
        button.type = 'button';
        button.className = 'copy';
        button.textContent = 'Copy';
        button.addEventListener('click', function () {
            return copyListing(button, listing);
        });
        return listing.append(button);
    };
    return navigator.clipboard ? Array.from(document.querySelectorAll('figure.code:not(.output)')).forEach(function (listing) {
        return addButton(listing);
    }) : null;
})();
