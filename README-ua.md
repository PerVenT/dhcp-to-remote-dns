# Модуль DHCP to Remote DNS (RFC 2136)

Модуль MikroTik RouterOS, який автоматично синхронізує імена хостів DHCP-клієнтів на віддалений DNS-сервер за допомогою безпечних динамічних оновлень DNS (аутентифікація TSIG).

## Огляд

Цей скрипт є **модульним компонентом** повноцінного фреймворку від **Christian Hesse** (@christian-hesse). Працює **виключно** як частина основного фреймворку і не може функціонувати самостійно.

## Вимоги

- MikroTik RouterOS v7.15
- Встановлений основний скрипт фреймворку
- Віддалений DNS-сервер з підтримкою TSIG (наприклад, BIND9 / Technitium DNS)
- Мережева зв'язок з DNS-сервером на порту 53/tcp

## Встановлення

### Крок 1: Створення скрипта в MikroTik

1. **Через WinBox:**
   - Перейдіть до: `System → Scripts`
   - Натисніть `+ New`
   - Ім'я: `dhcp-to-remote-dns`
   - Source: Вставте вміст скрипта
   - Натисніть `Apply`, потім `OK`

2. **Через Термінал:**
   ```bash
   /system script add name=dhcp-to-remote-dns source=[вставте вміст скрипта]
   ```

### Крок 2: Налаштування змінних

Відредагуйте скрипт і налаштуйте ці змінні:

```bash
:local remoteDnsIP "192.168.1.10"          # Remote DNS server IP
:local tsigKeyName "mikrotik-key"         # TSIG key name from DNS server
:local tsigSecret "your-base64-secret"    # TSIG secret (base64 encoded)
:local defaultTTL 300                           # TTL in seconds

:global Domain; # <- This variable must be defined in Global Environment 
```

### Крок 3: Планування скрипта

**Через WinBox:**
- Перейдіть до: `System → Scheduler`
- Натисніть `+ New`
- Ім'я: `dhcp-to-remote-dns-sync`
- On Event: `dhcp-to-remote-dns`
- Interval: `00:05:00` (налаштуйте за потребою)
- Натисніть `Apply`, потім `OK`

**Через Термінал:**
```bash
/system scheduler add name=dhcp-to-remote-dns-sync \
  on-event=dhcp-to-remote-dns interval=00:05:00 disabled=no
```

## Налаштування DNS-сервера (Technitium DNS)

### Етап 1: Налаштування TechnitiumDNS (Приймач)

Перш ніж MikroTik зможе надсилати оновлення, TechnitiumDNS має бути налаштований на їх прийом, знати вашу зону та довіряти вашому роутеру.

#### 1. Створіть авторитетну зону

1. Відкрийте веб-інтерфейс Technitium DNS
2. Перейдіть до: `Zones → Add Zone`
3. Налаштуйте:
   - **Domain Name:** `home.lab` (ім'я вашої локальної зони)
   - **Zone Type:** `Primary Zone`
4. Натисніть `Add`

#### 2. Створіть TSIG-ключ (Пароль аутентифікації)

Це секретний ключ, який доводить, що оновлення надсилає саме ваш MikroTik.

1. Перейдіть до: `Settings → TSIG → Add Key`
2. Налаштуйте:
   - **Key Name:** `mikrotik-key` (унікальний ідентифікатор/"логін")
   - **Algorithm:** `hmac-md5` (MikroTik підтримує тільки цей тип)
   - **Secret:** Ваш пароль у кодуванні base64
3. Натисніть `Add`

**Як згенерувати секрет у base64:**
```bash
# Linux/Mac
echo -n "ваш-пароль" | base64

# Або використайте онлайн-інструмент: https://www.base64encode.org/
```

#### 3. Дозвольте динамічні оновлення для вашої зони

1. Поверніться до списку `Zones` та натисніть вашу зону (`home.lab`)
2. Виберіть `Zone Options`
3. Знайдіть розділ `Dynamic Updates`
4. Налаштуйте:
   - **Allow Dynamic Updates:** Змініть з `Deny` на `Use Specified Network Access Control List (ACL)`
   - **Network Access Control List (ACL):** Введіть IP-адресу вашого роутера (наприклад, `192.168.88.1`)
     - Це гарантує, що навіть якщо ключ вкрадуть, оновлення прийматимуться лише з цієї IP-адреси

5. **Security Policy:**
   - Натисніть `Add` під Security Policy
   - **TSIG Key Name:** Виберіть створений TSIG-ключ
   - **Domain Name:** `*.home.lab.` (дозволяє оновлювати всі піддомени)
   - **Allowed Record Types:** `A` (безпечний варіант) або `ANY` (RouterOS створює тільки A записи)

6. Натисніть `Save`

✅ **Technitium DNS тепер готовий приймати безпечні оновлення для зони `home.lab`**

## Вирішення проблем

| Проблема | Рішення |
|----------|---------|
| Скрипт не запускається | Перевірте, чи планувальник увімкнено та має правильну назву події |
| DNS не оновлюється | Перевірте мережеву зв'язність з DNS-сервером на порту 53/tcp|
| Помилка TSIG-аутентифікації | Переконайтеся, що base64-секрет правильний та відповідає імені ключа |
| Записи не з'являються | Перевірте, чи ACL зони Technitium DNS включає IP-адресу роутера |

## Підтримка

Це модуль спільноти. Для вирішення проблем будь ласка, створіть заявку в [main репозиторії]

## Ліцензія

Цей проект розповсюджується під ліцензією GPL-3.0. Перегляньте файл [LICENSE](LICENSE) для деталей.