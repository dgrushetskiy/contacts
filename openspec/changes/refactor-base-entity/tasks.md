# Tasks

## 1. BaseEntity

- [ ] 1.1 Создать `model/entity/BaseEntity.java` (`@MappedSuperclass`, abstract) с полями
  `created_at`, `created_by`, `updated_at`, `changed_by`, `active`, `public_id` и `@PrePersist`.
  Проверка: класс компилируется, `@Column` совпадают с прежними (имена, nullable, length,
  `updatable = false`, `columnDefinition`).
- [ ] 1.2 Унаследовать `Contact` и `Phone` от `BaseEntity`, убрать продублированные поля
  и `@PrePersist`; дополнить `ContactPersistenceTest` проверкой `publicId` и `createdAt`
  у `Phone`.
  Проверка: все тесты зелёные.

## 2. Проверка маппинга и сборки

- [ ] 2.1 Прогнать `SPRING_PROFILES_ACTIVE=h2 ./mvnw verify`.
  Проверка: сборка зелёная, покрытие строк ≥ 80%, отчёт построен.
- [ ] 2.2 Поднять контекст с профилем `postgresql` (`ddl-auto: validate`).
  Проверка: `Started ContactsApplication` без ошибок валидации схемы.
