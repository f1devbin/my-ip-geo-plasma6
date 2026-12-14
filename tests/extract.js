// Extracts root-level JS functions from main.qml so tests run the exact shipped code.
const fs = require('fs');
const path = require('path');
// The shipped translation module, used for the English source strings (and for test_i18n.js).
const i18nSource = fs.readFileSync(path.join(__dirname, '../package/contents/ui/i18n.js'), 'utf8')
  .replace(/^\.pragma library\s*/, '');
const i18n = new Function(i18nSource + '\nreturn {SUPPORTED, NAMES, TRANSLATIONS, PLURALS, text, plural, format, normalize, languageName};')();
function extract(qmlPath, names) {
  const src = fs.readFileSync(qmlPath, 'utf8');
  const out = [];
  for (const name of names) {
    const start = src.indexOf('\n    function ' + name + '(');
    if (start < 0) throw new Error('function not found: ' + name);
    let i = src.indexOf('{', start), depth = 0, j = i;
    for (; j < src.length; j++) {
      if (src[j] === '{') depth++;
      else if (src[j] === '}') { depth--; if (depth === 0) break; }
    }
    out.push(src.slice(start + 1, j + 1));
  }
  return out.join('\n');
}
function load(qmlPath, names) {
  const code = extract(qmlPath, names || ['appDisplayName', 'appEndpoint', 'parseAppConnections', 'toggleAppExpanded']);
  const root = {
    appExpanded: {},
    // The functions under test call root.t()/root.tn(). Use the shipped English strings, so the
    // tests keep checking the exact output of the widget.
    t: (key, args) => i18n.text('en', key, args),
    tn: (key, n, args) => i18n.plural('en', key, n, args)
  };
  // QML imports i18n.js as I18n; pass the same module so functions that call it work in the tests.
  const f = new Function('root', 'I18n', code + '\nreturn {' + (names || ['appDisplayName', 'appEndpoint', 'parseAppConnections', 'toggleAppExpanded']).join(', ') + '};');
  const api = f(root, i18n);
  Object.assign(root, api);
  return root;
}
module.exports = { load, extract };
