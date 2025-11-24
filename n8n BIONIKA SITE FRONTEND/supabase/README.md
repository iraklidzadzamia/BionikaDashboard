# BIONIKA Admin Panel - Supabase Setup

## Database Migrations

Эта папка содержит SQL миграции для настройки базы данных Supabase для админ-панели BIONIKA.

### Порядок выполнения миграций

1. **001_create_services_table.sql**
   - Создает таблицу `services` с прайс-листом ветклиники
   - Добавляет все услуги из n8n workflow
   - Настраивает RLS для публичного чтения

2. **002_create_views_and_functions.sql**
   - Создает функции для парсинга JSONB данных
   - Создает views для извлечения контактов, записей, статистики
   - Создает materialized view для dashboard
   
3. **003_setup_rls_policies.sql**
   - Настраивает Row Level Security на таблицах
   - Создает таблицу `admin_users` для аутентификации
   - Добавляет политики доступа

### Как запустить миграции

#### Вариант 1: Через Supabase Dashboard (рекомендуется)

1. Зайди в [Supabase Dashboard](https://app.supabase.com)
2. Выбери свой проект BIONIKA
3. Открой **SQL Editor** в левом меню
4. Создай новый query
5. Скопируй содержимое `001_create_services_table.sql`
6. Нажми **Run** (F5)
7. Повтори шаги 4-6 для файлов `002` и `003`

#### Вариант 2: Через Supabase CLI

```bash
# Установи Supabase CLI
npm install -g supabase

# Залогинься
supabase login

# Свяжи с проектом
supabase link --project-ref your-project-ref

# Примени миграции
supabase db push
```

### После миграций

1. **Обнови email администратора** в таблице `admin_users`:
   ```sql
   UPDATE admin_users 
   SET email = 'your-email@example.com'
   WHERE email = 'admin@bionika.vet';
   ```

2. **Создай пользователя в Supabase Auth**:
   - Зайди в **Authentication** → **Users**
   - Нажми **Invite user**
   - Введи тот же email, что в таблице `admin_users`
   - Пользователь получит приглашение

3. **Обнови materialized view** (опционально):
   ```sql
   REFRESH MATERIALIZED VIEW mv_dashboard_stats;
   ```

### Настройка автоматического обновления

Для автоматического обновления materialized view создай PostgreSQL cron job:

```sql
-- Требует расширение pg_cron (доступно в Supabase)
SELECT cron.schedule(
  'refresh-dashboard-stats',
  '*/30 * * * *',  -- Каждые 30 минут
  $$REFRESH MATERIALIZED VIEW mv_dashboard_stats$$
);
```

### Проверка миграций

После выполнения всех миграций проверь:

```sql
-- Проверить таблицы
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public';

-- Проверить views
SELECT table_name FROM information_schema.views 
WHERE table_schema = 'public';

-- Проверить данные услуг
SELECT code, name_ru, price_gel, calendar_type FROM services;

-- Проверить контакты (если есть данные)
SELECT * FROM v_contacts LIMIT 5;

-- Проверить статистику
SELECT * FROM mv_dashboard_stats;
```

### Troubleshooting

**Ошибка: "function does not exist"**
- Убедись, что миграции запущены в правильном порядке
- Функции должны быть созданы до views

**Ошибка: "relation already exists"**
- Нормально, если перезапускаешь миграцию
- Используется `IF NOT EXISTS` и `OR REPLACE`

**Нет данных в views**
- Проверь, есть ли записи в `n8n_chat_histories`
- Views фильтруют пустые значения - это нормально

### Структура данных

```
n8n_chat_histories (существующая)
├── session_id (ManyChat user ID)
├── message (JSONB) - вся история диалога
└── ... (остальные поля не используются)

services (новая)
├── код услуги
├── названия на 3 языках
├── цены
└── длительность

admin_users (новая)
├── email
├── роль (admin/viewer)
└── метаданные

Views (автоматически):
├── v_contacts - извлеченные контакты
├── v_bookings - найденные записи
├── v_daily_statistics - статистика по дням
└── v_service_popularity - популярность услуг
```

### Security

- ✅ RLS включен на всех таблицах
- ✅ Анонимные пользователи не имеют доступа к чатам
- ✅ Только authenticated пользователи читают данные
- ✅ Service role (n8n) имеет полный доступ
- ✅ Услуги доступны публично (только для чтения)

---

**Следующий шаг:** Создание Next.js приложения для админ-панели
