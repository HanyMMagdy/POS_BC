(function () {
    'use strict';

    var host = document.getElementById('controlAddIn');
    var data = null;
    var show = { d: true, c: true, n: true };
    var fmt = new Intl.NumberFormat(undefined, { minimumFractionDigits: 2, maximumFractionDigits: 2 });

    var info = el('div', 'cg-info');
    var scroll = el('div', 'cg-scroll');
    host.appendChild(info);
    host.appendChild(scroll);
    scroll.addEventListener('click', onClick);

    function el(tag, cls, text) {
        var e = document.createElement(tag);
        if (cls) { e.className = cls; }
        if (text !== undefined && text !== null) { e.textContent = text; }
        return e;
    }

    function isZero(v) { return Math.abs(v) < 0.005; }

    function pick(pair, key) {
        if (key === 'd') { return pair[0]; }
        if (key === 'c') { return pair[1]; }
        return pair[0] - pair[1];
    }

    function addValueCells(tr, pair, measures, extraClass, company, accountNo) {
        measures.forEach(function (m, i) {
            var v = pick(pair, m.k);
            var td = el('td', 'cg-num' + (extraClass ? ' ' + extraClass : '') + (i === 0 ? ' cg-first' : ''));
            if (!isZero(v)) {
                td.textContent = fmt.format(v);
                if (v < 0) { td.classList.add('neg'); }
            }
            if (company !== null) {
                td.setAttribute('data-co', company);
                td.setAttribute('data-no', accountNo);
            }
            tr.appendChild(td);
        });
    }

    function message(text) {
        scroll.textContent = '';
        scroll.appendChild(el('div', 'cg-msg', text));
    }

    function render() {
        scroll.textContent = '';
        if (!data) { info.textContent = ''; return; }

        info.textContent = 'Period: ' + (data.from || 'beginning') + ' .. ' + (data.to || 'end') +
            '   |   ' + data.companies.length + ' companies   |   ' + data.rows.length + ' accounts' +
            '   |   click a cell to see the ledger entries';

        var measures = [];
        if (show.d) { measures.push({ k: 'd', t: 'Debit' }); }
        if (show.c) { measures.push({ k: 'c', t: 'Credit' }); }
        if (show.n) { measures.push({ k: 'n', t: 'Net Change' }); }

        if (!data.companies.length) {
            message('No companies are included. Open "Companies" and tick Include (use "Load Companies" to list them).');
            return;
        }
        if (!measures.length) {
            message('Select at least one column: Debit, Credit or Net Change.');
            return;
        }

        var table = el('table', 'cg');
        var thead = el('thead');
        var r1 = el('tr');
        var r2 = el('tr');

        var thNo = el('th', 'cg-fix cg-no', 'G/L No.');
        thNo.rowSpan = 2;
        var thName = el('th', 'cg-fix cg-name', 'Name');
        thName.rowSpan = 2;
        r1.appendChild(thNo);
        r1.appendChild(thName);

        data.companies.forEach(function (c) {
            var th = el('th', 'cg-co', c.caption);
            th.colSpan = measures.length;
            th.title = c.name;
            r1.appendChild(th);
            measures.forEach(function (m, i) {
                r2.appendChild(el('th', 'cg-sub' + (i === 0 ? ' cg-first' : ''), m.t));
            });
        });
        var thTot = el('th', 'cg-co cg-tot', 'All Companies');
        thTot.colSpan = measures.length;
        r1.appendChild(thTot);
        measures.forEach(function (m, i) {
            r2.appendChild(el('th', 'cg-sub cg-tot' + (i === 0 ? ' cg-first' : ''), m.t));
        });
        thead.appendChild(r1);
        thead.appendChild(r2);
        table.appendChild(thead);

        var tbody = el('tbody');
        data.rows.forEach(function (r) {
            var tr = el('tr', 't' + r.type);
            tr.appendChild(el('td', 'cg-fix cg-no', r.no));
            var tdName = el('td', 'cg-fix cg-name', r.name);
            tdName.style.paddingLeft = (8 + (r.indent || 0) * 14) + 'px';
            tr.appendChild(tdName);
            data.companies.forEach(function (c, i) {
                addValueCells(tr, r.c[i] || [0, 0], measures, '', c.name, r.no);
            });
            addValueCells(tr, r.t, measures, 'cg-tot', null, null);
            tbody.appendChild(tr);
        });
        table.appendChild(tbody);

        var tfoot = el('tfoot');
        var fr = el('tr');
        fr.appendChild(el('td', 'cg-fix cg-no', ''));
        fr.appendChild(el('td', 'cg-fix cg-name', 'Total (posting accounts)'));
        data.companies.forEach(function (c, i) {
            addValueCells(fr, data.foot.c[i] || [0, 0], measures, '', null, null);
        });
        addValueCells(fr, data.foot.t, measures, 'cg-tot', null, null);
        tfoot.appendChild(fr);
        table.appendChild(tfoot);

        scroll.appendChild(table);
    }

    function onClick(e) {
        var td = e.target.closest ? e.target.closest('td') : null;
        if (!td || !td.hasAttribute('data-co')) { return; }
        Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('CellClicked',
            [td.getAttribute('data-co'), td.getAttribute('data-no')]);
    }

    window.LoadMatrix = function (json) {
        data = JSON.parse(json);
        render();
    };

    window.SetColumns = function (d, c, n) {
        show.d = !!d;
        show.c = !!c;
        show.n = !!n;
        render();
    };

    Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('ControlReady', []);
})();
