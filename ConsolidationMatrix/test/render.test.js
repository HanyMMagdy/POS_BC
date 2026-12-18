const fs = require('fs');
const path = require('path');
const assert = require('assert');
const { JSDOM } = require('jsdom');

const script = fs.readFileSync(path.join(__dirname, '..', 'src', 'ControlAddIn', 'consgrid.js'), 'utf8');

function boot() {
    const dom = new JSDOM('<!DOCTYPE html><body><div id="controlAddIn"></div></body>', { runScripts: 'outside-only' });
    const events = [];
    dom.window.Microsoft = { Dynamics: { NAV: { InvokeExtensibilityMethod: (n, a) => events.push([n, a]) } } };
    dom.window.eval(script);
    return { w: dom.window, d: dom.window.document, events };
}

const sample = {
    from: '01/01/26', to: '12/18/26',
    companies: [{ name: 'CRONUS', caption: 'Cronus' }, { name: 'B', caption: 'Branch B' }],
    rows: [
        { no: '1000', name: '<b>Cash</b> & Bank', type: 0, indent: 1, c: [[100, 150], [20, 20]], t: [120, 170] },
        { no: '2000', name: 'Sales', type: 4, indent: 0, c: [[0, 0], [5, 0]], t: [5, 0] }
    ],
    foot: { c: [[100, 150], [25, 20]], t: [125, 170] }
};

// ControlReady is raised on startup
let { w, d, events } = boot();
assert.strictEqual(events[0][0], 'ControlReady');

// 2 company headers + the All Companies header
w.LoadMatrix(JSON.stringify(sample));
assert.strictEqual(d.querySelectorAll('th.cg-co').length, 3, 'company header cells');

// net -50 for CRONUS row 1000 -> red cell; 3 sub-columns per company
const neg = d.querySelectorAll('td.neg');
assert.ok(neg.length >= 2, 'negative cells get class neg, got ' + neg.length);
assert.ok(/50/.test(neg[0].textContent), 'negative cell shows -50');

// names are text, not HTML
assert.strictEqual(d.querySelectorAll('tbody b').length, 0, 'no HTML injected');
assert.ok(d.body.textContent.includes('<b>Cash</b> & Bank'));

// click raises CellClicked with company and account
d.querySelector('td[data-co="CRONUS"]').click();
const ev = events[events.length - 1];
assert.strictEqual(ev[0], 'CellClicked');
assert.deepStrictEqual(Array.from(ev[1]), ['CRONUS', '1000']);

// toggles: only Net Change -> 1 sub-column per company
w.SetColumns(false, false, true);
assert.strictEqual(d.querySelector('th.cg-co').colSpan, 1);

// all toggles off -> message, no table
w.SetColumns(false, false, false);
assert.strictEqual(d.querySelectorAll('table.cg').length, 0);
assert.ok(d.querySelector('.cg-msg').textContent.includes('at least one'));

// no companies -> message
w.SetColumns(true, true, true);
w.LoadMatrix(JSON.stringify({ from: '', to: '', companies: [], rows: [], foot: { c: [], t: [0, 0] } }));
assert.ok(d.querySelector('.cg-msg').textContent.includes('No companies'));

console.log('render tests passed');
