// v6.1.63: the language setting and the translation dictionary shipped with the widget
const assert = require('assert');
const fs = require('fs');
const path = require('path');
const uiDir = path.dirname(process.argv[2]);
const i18nSource = fs.readFileSync(path.join(uiDir, 'i18n.js'), 'utf8').replace(/^\.pragma library\s*/, '');
const I18n = new Function(i18nSource + '\nreturn {TRANSLATIONS, SUPPORTED, PLURALS, text, plural, normalize, languageName};')();
const { load } = require('./extract');
const root = load(process.argv[2], ['systemLanguage', 'resolveLanguage']);
let passed = 0;
function t(name, fn) { fn(); passed++; console.log('ok  -', name); }

// Every English string passed to root.t() in the QML files, including the month abbreviations.
function uiKeys() {
  const keys = new Set();
  for (const file of fs.readdirSync(uiDir).filter(f => f.endsWith('.qml'))) {
    const src = fs.readFileSync(path.join(uiDir, file), 'utf8');
    for (const m of src.matchAll(/root\.t\(\s*"((?:[^"\\]|\\.)*)"/g))
      keys.add(m[1].replace(/\\(["\\])/g, '$1'));
  }
  ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'].forEach(m => keys.add(m));
  return keys;
}

t('every language translates every string used in the UI', () => {
  const keys = uiKeys();
  assert(keys.size > 300, 'unexpectedly few UI strings: ' + keys.size);
  assert.deepStrictEqual(I18n.SUPPORTED, ['en', 'de', 'fr', 'es', 'it', 'pt', 'zh', 'ru']);
  for (const lang of I18n.SUPPORTED.filter(l => l !== 'en')) {
    const missing = [...keys].filter(k => !(k in I18n.TRANSLATIONS[lang]));
    const extra = Object.keys(I18n.TRANSLATIONS[lang]).filter(k => !keys.has(k));
    assert.deepStrictEqual(missing, [], lang + ': untranslated strings');
    assert.deepStrictEqual(extra, [], lang + ': translations for unknown strings');
  }
});

t('every translation keeps the placeholders of its English string', () => {
  const placeholders = s => (s.match(/%[1-9]\d*/g) || []).sort();
  for (const lang of I18n.SUPPORTED.filter(l => l !== 'en')) {
    for (const [key, value] of Object.entries(I18n.TRANSLATIONS[lang]))
      assert.deepStrictEqual(placeholders(value), placeholders(key), lang + ': ' + key + ' -> ' + value);
  }
});

t('every counted noun used by the UI exists in every language', () => {
  const used = new Set();
  for (const file of fs.readdirSync(uiDir).filter(f => f.endsWith('.qml'))) {
    const src = fs.readFileSync(path.join(uiDir, file), 'utf8');
    for (const m of src.matchAll(/root\.tn\(\s*"([a-zA-Z]+)"/g)) used.add(m[1]);
  }
  assert(used.size >= 12, 'unexpectedly few counted nouns: ' + used.size);
  const placeholders = s => (s.match(/%[1-9]\d*/g) || []).sort();
  for (const noun of used) assert(I18n.PLURALS[noun], 'no plural forms for ' + noun);
  for (const [noun, byLang] of Object.entries(I18n.PLURALS)) {
    for (const lang of I18n.SUPPORTED)
      assert(byLang[lang], noun + ': no form for ' + lang);
    for (const [lang, forms] of Object.entries(byLang))
      for (const [form, value] of Object.entries(forms))
        assert.deepStrictEqual(placeholders(value), ['%1'], noun + ' ' + lang + ' ' + form);
  }
});

t('text() falls back to English and replaces numbered arguments', () => {
  assert.strictEqual(I18n.text('de', 'Country: %1', ['Deutschland']), 'Land: Deutschland');
  assert.strictEqual(I18n.text('ru', 'Country: %1', ['Россия']), 'Страна: Россия');
  assert.strictEqual(I18n.text('xx', 'Country: %1', ['Nowhere']), 'Country: Nowhere');
  assert.strictEqual(I18n.text('ru', 'not a translated key %1', ['x']), 'not a translated key x');
});

t('plural() uses the right form for 1, 2-4 and 5+ in Russian', () => {
  assert.strictEqual(I18n.plural('ru', 'device', 1), '1 устройство');
  assert.strictEqual(I18n.plural('ru', 'device', 3), '3 устройства');
  assert.strictEqual(I18n.plural('ru', 'device', 11), '11 устройств');
  assert.strictEqual(I18n.plural('ru', 'device', 21), '21 устройство');
  assert.strictEqual(I18n.plural('ru', 'device', 112), '112 устройств');
});

t('plural() uses singular and plural in the other languages', () => {
  assert.strictEqual(I18n.plural('en', 'address', 1), '1 address');
  assert.strictEqual(I18n.plural('en', 'address', 2), '2 addresses');
  assert.strictEqual(I18n.plural('de', 'address', 1), '1 Adresse');
  assert.strictEqual(I18n.plural('fr', 'address', 0), '0 adresse');
  assert.strictEqual(I18n.plural('zh', 'address', 9), '9 个地址');
});

t('normalize(): locale codes, System and unknown values', () => {
  assert.strictEqual(I18n.normalize('de_DE'), 'de');
  assert.strictEqual(I18n.normalize('pt-BR'), 'pt');
  assert.strictEqual(I18n.normalize('zh_CN'), 'zh');
  assert.strictEqual(I18n.normalize('ru_RU.UTF-8'), 'ru');
  assert.strictEqual(I18n.normalize('xx_YY'), 'en');
  assert.strictEqual(I18n.normalize(''), 'en');
});

t('resolveLanguage(): system follows Qt.locale(), an explicit choice wins', () => {
  root.systemLanguage = () => 'de';
  assert.strictEqual(root.resolveLanguage(''), 'de');
  assert.strictEqual(root.resolveLanguage('system'), 'de');
  assert.strictEqual(root.resolveLanguage('fr_FR'), 'fr');
  assert.strictEqual(root.resolveLanguage('bogus'), 'en');
});

console.log(passed + ' passed');
