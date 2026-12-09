# Proposal

## Why

`Contact` и `Phone` дублируют одинаковый аудит-блок: шесть полей (`created_at`,
`created_by`, `updated_at`, `changed_by`, `active`, `public_id`) и `@PrePersist`
с генерацией UUID. При появлении новых сущностей копия размножится, а расхождение
в аннотациях даст незаметное расхождение со схемой.

## What Changes

- Абстрактный `BaseEntity` с `@MappedSuperclass` в `model/entity`: шесть полей
  и `@PrePersist`.
- `Contact` и `Phone` наследуют `BaseEntity`; у них остаются только `id`, собственные
  колонки и связи.
- Маппинг, схема и поведение не меняются—это рефакторинг.

## Scope

- Рефакторинг сущностей без изменения схемы БД.
- Дополнение теста: аудит-поля проверяются и у `Phone`.

## Non-goals

- Перенос `id` в базовый класс: у сущностей разные последовательности.
- Изменение `equals`/`hashCode`.
- Схема БД, миграции, сервисный и API-слой.
- Выделение `public_id` в отдельный уровень наследования.

## Capabilities

### New Capabilities

Нет: поведение не меняется, дельта-спеки не создаются (`skip_specs: true`).

### Modified Capabilities

Нет. Требования `contact-persistence` остаются в силе без изменений.

## Impact

- `src/main/java/ru/gothmog/ws/contacts/model/entity/BaseEntity.java`—новый файл.
- `Contact.java` и `Phone.java`—короче на шесть полей и метод.
- `ContactPersistenceTest`—дополнительные утверждения для `Phone`; гейт покрытия 80%
  сохраняется.
- Профиль PostgreSQL с `ddl-auto: validate` подтверждает, что маппинг не сдвинулся.
