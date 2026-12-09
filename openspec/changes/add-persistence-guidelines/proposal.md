# Proposal

## Why

Решения для persist-слоя (List против Set, стратегии загрузки, каскады) уже приняты, но
разбросаны по design-документам отдельных изменений. Новому участнику негде посмотреть,
какое решение подходит в какой ситуации и почему. Нужен единый справочник в репозитории.

## What Changes

- Новый документ `docs/persistence-choices.md`: коллекции JPA (List/bag против Set,
  O-большое, `equals`/`hashCode`, порядок загрузки), стратегии загрузки (LAZY/EAGER, N+1,
  `join fetch`/`@EntityGraph`/`@BatchSize`), связи (owning side, cascade, orphanRemoval),
  таблица решений с привязкой к проекту.
- Код, схема и конфигурация не меняются.

## Scope

- Справочник по выбору решений для persist-слоя.
- Привязка к текущему коду: `Contact.phones`, `public_id`, `UNIQUE (contact_id, phone)`,
  гейт покрытия 80%.

## Non-goals

- Изменение кода, схемы, миграций, конфигурации.
- Пересмотр текущего выбора `List` + `LAZY`—он фиксируется как рекомендуемый.
- Полный учебник по Hibernate; только выбор в рамках этого проекта.

## Capabilities

### New Capabilities

Нет—документ не меняет поведение, дельта-спеки не создаются (`skip_specs: true`).

### Modified Capabilities

Нет. Требования `contact-persistence` и `contact-phones` остаются без изменений.

## Impact

- `docs/persistence-choices.md`—новый файл.
- Код, сборка и тесты не затрагиваются.
