---
description: Проверить готовность релиза без публикации (тесты, сборка, версия, эффективность)
agent: release-verifier
---

Проверь готовность проекта к релизу. Дополнительный контекст/версия: $ARGUMENTS.

Загрузи skill `release-guard`. Ничего не редактируй и не публикуй. Проверь `git status --short` и
`git diff --check`, запусти `tests/run.sh`, `./build.sh`, `tools/efficiency-audit.sh --bench`
(при отсутствии сети — `--offline`). Сверь версию в `package/metadata.json`, футере `main.qml`,
`README.md` и верхнем заголовке `CHANGELOG.md`; проверь, что release notes не пустые. Отдельно
перечисли, что останется ручным шагом (коммит/тег/пуш, GitHub release, обновление KDE Store).
Ответ дай на русском.
