# Design

## Context

Мотивация — в `proposal.md`. Технические факты, определяющие подход:

- Единый мастер `db/db.changelog-master.yaml` подключает `changelog/changelog-v1.0-cumulative.yml`,
  а тот — три SQL-файла `v1.0/`.
- `.env` подмешивается через `optional:file:./.env[.properties]` и задаёт значения под PostgreSQL:
  `DB_LIQUIBASE_SCHEMA=liquibase_schema`, `CHANGE_LOG_PATH=classpath:db/db.changelog-master.yaml`,
  `LIQUIBASE_ENABLED=true`. `application-h2.yml` резолвит `change-log` и `liquibase-schema`
  через эти переменные, поэтому профиль фактически запускает postgres-мастер и ищет схему,
  которой в in-memory H2 нет.
- `1.0.1` не имеет `--dbms`, `1.0.2` и `1.0.3` помечены `--dbms postgresql`.
- H2 2.5.252 не поддерживает частичные индексы; `DEFAULT nextval(...)` даёт синтаксическую
  ошибку и в `MODE=PostgreSQL`.

## Goals / Non-Goals

**Goals:**

- Профиль `h2` поднимает контекст, применяет миграции и создаёт таблицы, повторяющие целевое
  состояние схемы.
- Тестовый профиль не зависит от значений `.env`, рассчитанных на PostgreSQL.

**Non-Goals:**

- Воспроизведение истории миграций в H2 — только целевое состояние.
- Проверка инварианта «не более одного активного основного номера» на H2.
- Любые изменения схемы и миграций PostgreSQL.

## Decisions

**D1. Отдельный H2-changelog, а не правка существующих файлов.**
Альтернативы:

- добавить `--dbms postgresql` в `1.0.1` — запрещено: применённый changeset, нарушает N-1;
- H2 `MODE=PostgreSQL` — проверено, не помогает: `DEFAULT nextval(...)` остаётся ошибкой;
- отключить Liquibase в профиле `h2` — контекст поднимется, но таблиц не будет, и проверка
  «миграции применяются» потеряет смысл;
- Testcontainers с реальным PostgreSQL — точнее по диалекту, но требует Docker, удорожает
  `./mvnw verify` и меняет критерий приёмки, названный для профиля `h2`.

Выбрано: собственный мастер `db/h2/db.changelog-master-h2.yaml`, подключаемый только профилем `h2`.

**D2. H2-changelog описывает целевое состояние одним changeset.**
База создаётся заново на каждый запуск, история не нужна. Один changeset `DGrushetskiy:h2-1.0.0`
создаёт `contacts` без телефонных колонок, `phones` со ссылкой на `contacts`, последовательности,
уникальные ограничения (`public_id`, `contact_id + phone`) и индекс по `contact_id`.
Rollback удаляет таблицы и последовательности — по правилу 4 стандарта.

**D3. Профиль `h2` задаёт параметры Liquibase литералами.**
`application-h2.yml`: `change-log: classpath:db/h2/db.changelog-master-h2.yaml`,
`liquibase-schema: main`, `default-schema: main`. Плейсхолдеры `CHANGE_LOG_PATH` и
`DB_LIQUIBASE_SCHEMA` в профиле не используются: иначе импорт `.env` подставит postgres-мастер
и несуществующую схему. `LIQUIBASE_ENABLED=true` из `.env` остаётся нужным и не мешает.

**D4. Диалектные отличия H2 фиксируются явно.**
`TIMESTAMPTZ` → `TIMESTAMP WITH TIME ZONE`, `gen_random_uuid()` → `RANDOM_UUID()`,
`DEFAULT nextval('seq')` → `DEFAULT NEXT VALUE FOR seq`. Частичный индекс
`idx_phones_primary_unq ... WHERE is_primary AND active` не создаётся: H2 его не поддерживает,
ограничение остаётся проверяемым только на PostgreSQL.

Liquibase не переключает схему соединения для SQL-changeset (в PostgreSQL это делает
`search_path`), поэтому объекты H2-changelog квалифицированы схемой `main` явно: иначе
таблицы создаются в `PUBLIC`, а `DATABASECHANGELOG` — в `main`, и схема расходится
с PostgreSQL. Это выяснилось при сверке структуры (задача 3.2).

**D5. Идентификаторы changeset в H2 независимы от PostgreSQL.**
`h2-1.0.0` не пересекается с `1.0.1`–`1.0.3`: истории профилей не связаны, а совпадающие id
затрудняли бы чтение `DATABASECHANGELOG`.

## Risks / Trade-offs

- **Расхождение H2-схемы и PostgreSQL при будущих миграциях** → правило: правка `v1.0/*`
  сопровождается правкой H2-changelog в том же изменении; в задачи добавлена сверка колонок
  и ограничений.
- **H2 не выражает инвариант основного номера** → принято сознательно; фиксируется комментарием
  в H2-changelog, проверка остаётся на PostgreSQL.
- **`.env` продолжает подмешиваться в тесты** → ключевые параметры заданы в профиле литералами;
  остальные значения (`DB_SCHEMA=main`) безвредны.
- **Дублирование DDL** в двух диалектах → цена изоляции от Testcontainers; риск ограничен
  тестовым профилем.

## Migration Plan

1. Добавить `db/h2/` с H2-совместимым мастером и changeset.
2. Переключить `application-h2.yml` на этот мастер и схему `main`.
3. Прогнать `SPRING_PROFILES_ACTIVE=h2 ./mvnw verify`; при откате — вернуть `application-h2.yml`
   и удалить каталог `db/h2/`.

## Open Questions

Нет.
