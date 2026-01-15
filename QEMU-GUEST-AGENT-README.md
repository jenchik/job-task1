# QEMU Guest Agent Init Script for Alpine Linux

Скрипт для управления qemu-guest-agent на Alpine Linux без systemd, systemctl, openrc и подобных систем инициализации. Поддерживает автозапуск при перезагрузке ОС.

## Возможности

- ✅ Запуск, остановка и перезапуск qemu-guest-agent
- ✅ Проверка статуса службы
- ✅ Автоматический запуск при загрузке системы (несколько методов)
- ✅ Управление PID файлом
- ✅ Логирование работы службы
- ✅ Graceful shutdown с fallback на force kill
- ✅ Полностью совместим с Alpine Linux без systemd/openrc

## Требования

- Alpine Linux
- Установленный пакет qemu-guest-agent

## Установка

### 1. Установка qemu-guest-agent

```bash
apk add qemu-guest-agent
```

### 2. Скачивание и установка скрипта

```bash
# Скопируйте скрипт в удобное место
cp qemu-guest-agent.sh /usr/local/bin/qemu-ga
chmod +x /usr/local/bin/qemu-ga
```

Или установите в любое другое место:

```bash
chmod +x qemu-guest-agent.sh
```

## Использование

### Основные команды

```bash
# Запустить qemu-guest-agent
./qemu-guest-agent.sh start

# Остановить qemu-guest-agent
./qemu-guest-agent.sh stop

# Перезапустить qemu-guest-agent
./qemu-guest-agent.sh restart

# Проверить статус
./qemu-guest-agent.sh status
```

### Установка автозапуска

Скрипт поддерживает три метода автозапуска для максимальной совместимости:

```bash
# Установить автозапуск (требуются права root)
sudo ./qemu-guest-agent.sh install-autostart
```

Это создаст:
1. **`/etc/local.d/qemu-ga.start`** - предпочтительный метод для Alpine Linux
2. **Символическую ссылку в `/etc/init.d/`** - для совместимости
3. **Запись в crontab с `@reboot`** - резервный метод

### Удаление автозапуска

```bash
sudo ./qemu-guest-agent.sh uninstall-autostart
```

## Конфигурация

Скрипт использует следующие настройки по умолчанию:

```bash
DAEMON="/usr/bin/qemu-ga"                           # Путь к демону
PIDFILE="/var/run/qemu-ga.pid"                     # Файл с PID процесса
LOGFILE="/var/log/qemu-ga.log"                     # Файл логов
DAEMON_ARGS="-m virtio-serial -p /dev/vport0p1 -l ${LOGFILE} -d"
```

Вы можете изменить эти параметры, отредактировав начало скрипта.

### Настройка параметров демона

Параметры по умолчанию:
- `-m virtio-serial` - использовать virtio-serial транспорт
- `-p /dev/vport0p1` - путь к виртуальному последовательному порту
- `-l ${LOGFILE}` - путь к файлу логов
- `-d` - запуск в режиме демона

Для других конфигураций (например, isa-serial) измените `DAEMON_ARGS`:

```bash
# Для isa-serial:
DAEMON_ARGS="-m isa-serial -p /dev/ttyS0 -l ${LOGFILE} -d"
```

## Проверка работы

После установки и запуска проверьте статус:

```bash
./qemu-guest-agent.sh status
```

Проверьте логи:

```bash
tail -f /var/log/qemu-ga.log
```

Проверьте, что процесс запущен:

```bash
ps aux | grep qemu-ga
```

## Тестирование из хост-системы

После запуска guest agent можно протестировать его из хост-системы (с правами на управление VM):

```bash
# Получить информацию о гостевой ОС
virsh qemu-agent-command <vm-name> '{"execute":"guest-info"}'

# Выполнить ping
virsh qemu-agent-command <vm-name> '{"execute":"guest-ping"}'

# Получить сетевые интерфейсы
virsh qemu-agent-command <vm-name> '{"execute":"guest-network-get-interfaces"}'
```

Или через QEMU монитор:

```bash
qemu-system-x86_64 -monitor stdio ...
# В мониторе:
(qemu) info qtree | grep virtio-serial
```

## Устранение неполадок

### Служба не запускается

1. Проверьте, что установлен qemu-guest-agent:
   ```bash
   which qemu-ga
   apk info qemu-guest-agent
   ```

2. Проверьте, существует ли устройство virtio:
   ```bash
   ls -l /dev/vport*
   ```

3. Проверьте логи:
   ```bash
   cat /var/log/qemu-ga.log
   ```

### Автозапуск не работает

1. Проверьте, что скрипт установлен:
   ```bash
   ls -l /etc/local.d/qemu-ga.start
   ls -l /etc/init.d/qemu-ga
   crontab -l | grep qemu-ga
   ```

2. Убедитесь, что файлы имеют права на выполнение:
   ```bash
   chmod +x /etc/local.d/qemu-ga.start
   ```

3. Для метода `/etc/local.d/` убедитесь, что служба local включена (если используется OpenRC):
   ```bash
   rc-update add local default
   ```

### Устройство не найдено

Если `/dev/vport0p1` не существует, возможно нужно:

1. Проверить конфигурацию VM в QEMU/libvirt
2. Добавить virtio-serial устройство:
   ```xml
   <channel type='unix'>
     <target type='virtio' name='org.qemu.guest_agent.0'/>
   </channel>
   ```

3. Или использовать isa-serial:
   ```bash
   DAEMON_ARGS="-m isa-serial -p /dev/ttyS0 -l ${LOGFILE} -d"
   ```

## Совместимость

Протестировано на:
- Alpine Linux 3.x
- Системах без systemd
- Системах без OpenRC
- Минимальных контейнерных образах

## Лицензия

Этот скрипт распространяется "как есть" без каких-либо гарантий.

## Дополнительная информация

- [QEMU Guest Agent Documentation](https://wiki.qemu.org/Features/GuestAgent)
- [Alpine Linux Wiki](https://wiki.alpinelinux.org/)
- [virtio-serial documentation](https://www.linux-kvm.org/page/Virtio)
