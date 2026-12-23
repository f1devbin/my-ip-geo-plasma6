---
description: Добавить или обновить строки интерфейса и переводы во всех 7 языках
agent: plasma-engineer
---

Обнови локализацию интерфейса. Задача или строки: $ARGUMENTS.

Загрузи skill `plasma-i18n`. Найди новые или изменённые вызовы `root.t("...")` / `root.tn("...")`
в `package/contents/ui/*.qml`, добавь точные английские ключи и переводы для всех 7 языков в
`package/contents/ui/i18n.js` (не-en: de, fr, es, it, pt, zh, ru). Для счётных существительных
добавь формы во все 8 языков в `PLURALS` по правилам языка. Сохрани плейсхолдеры `%1`, `%2`.
Запусти `node tests/test_i18n.js package/contents/ui/main.qml`, `tests/run.sh` и
`./build.sh`. Не коммить и не публикуй. Ответ дай на русском.
