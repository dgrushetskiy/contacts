# Proposal

## Why

ADR-001 объявляет OpenAPI-контракт единственным источником истины, но контракта в проекте
нет, генератор не настроен, а единственный DTO (`ContactResponse`) написан вручную — ровно
тот случай, который ADR отвергает. Без контракта нельзя реализовать API и синхронизировать
документацию с кодом.

## What Changes

- Контракт `src/main/resources/openapi/contacts-api.yaml`: эндпоинты контактов (создание,
  чтение, список, обновление, удаление) и телефонов в составе контакта, схемы request/response,
  правила валидации, пагинация списка.
- `openapi-generator-maven-plugin`: генерация интерфейсов контроллеров и DTO в
  `target/generated-sources/openapi`.
- MapStruct: зависимости, процессор и мапперы DTO ↔ entity.
- Удаление ручного `ContactResponse` — его заменяет сгенерированный тип.

## Scope

- Контракт, генератор, сгенерированные интерфейсы и DTO.
- Мапперы MapStruct между сгенерированными моделями и сущностями.
- Проверка, что сборка генерирует код и проходит гейт покрытия.

## Non-goals

- Реализация контроллеров и сервисов — отдельные изменения; генерируются только интерфейсы.
- Изменение схемы БД и сущностей (они появляются в `add-contact-entity-repository`).
- Авторизация и видимость контактов: внешний auth-сервис, контракт не зафиксирован.
- Правка ADR-001.

## Capabilities

### New Capabilities

- `contacts-api`: контракт API контактов и телефонов, модели запросов и ответов, правила
  валидации и пагинации.

### Modified Capabilities

Нет.

## Impact

- `pom.xml` — генератор OpenAPI и MapStruct.
- `src/main/resources/openapi/` — новый контракт.
- `target/generated-sources/openapi` — генерируемый код, в репозиторий не попадает.
- Удаление `src/main/java/ru/gothmog/ws/contacts/model/payload/response/ContactResponse.java`.
- Риск: версия `openapi-generator` должна поддерживать Spring Boot 4 / Spring 7 —
  проверяется первым шагом до написания контракта.
