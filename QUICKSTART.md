# СИСТЕМА ГОТОВА К РАБОТЕ ✅

## Состояние

Все компоненты инициализированы и готовы:

✅ **robotics** - MAVROS подключён, Bridge Node работает  
✅ **simulation** - PX4 SITL запущен, Gazebo инициализирован, дрон готов к полёту  
✅ **ai** - Image Processor инициализирован и слушает топики  

```
PX4 Status: INFO [commander] Ready for takeoff!
MAVROS: Connected and routing commands
Bridge: /ai/cmd_vel -> /mavros/setpoint_velocity/cmd_vel_unstamped
```

---

## Как использовать

### 1️⃣ Запустить систему

```bash
cd ~/Documents/ros2_project
xhost +local:docker  # Разрешить доступ к X11
docker compose up --build
```

### 2️⃣ Управление дроном

**Движение вперёд:**
```bash
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: 0.5, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0}' --times 10
"
```

**Поворот влево:**
```bash
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: 0, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0.5}' --times 10
"
```

**Посмотреть позицию дрона:**
```bash
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic echo /mavros/local_position/pose
"
```

### 3️⃣ Проверить статус

```bash
./status.sh
```

---

## Архитектура системы

```
┌─────────────────────────────────────────────────────────────┐
│              DOCKER COMPOSE NETWORK (drone_net)             │
│                                                             │
│  ┌──────────────┐      ┌──────────────┐     ┌──────────┐   │
│  │ simulation   │      │ robotics     │     │    ai    │   │
│  │ ┌──────────┐ │      │ ┌──────────┐ │     │ ┌──────┐ │   │
│  │ │ PX4 SITL │ │──UDP─→│ MAVROS   │ │     │ │ Image│ │   │
│  │ │ Gazebo   │ │:14540 │ FastDDS  │─┼────→│ │Proc. │ │   │
│  │ │ iris_cam │ │      │ Bridge   │ │     │ │      │ │   │
│  │ └──────────┘ │      │ Node     │ │     │ └──────┘ │   │
│  │              │      │ :11811   │ │     │          │   │
│  └──────────────┘      └──────────┘ │     └──────────┘   │
│                               ↑      │          ↑         │
│                               └──────┴──────────┘         │
│                         ROS Topics Exchange                │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### Топики

| Топик | Тип | Назначение |
|-------|-----|-----------|
| `/ai/cmd_vel` | Twist | **ВЫ ПИШЕТЕ ЗДЕСЬ** команды управления |
| `/mavros/setpoint_velocity/cmd_vel_unstamped` | Twist | Команды для PX4 (автоматический проброс) |
| `/mavros/local_position/pose` | PoseStamped | Позиция дрона (читайте отсюда) |
| `/iris_camera/image_raw` | Image | Видеопоток (в разработке) |

---

## Ограничения и известные проблемы

⚠️ **Видеопоток не публикуется** - плагин камеры Gazebo ROS не интегрирован  
✅ **Управление дроном работает** - можно командовать через `/ai/cmd_vel`  
✅ **Телеметрия доступна** - читайте позицию из `/mavros/local_position/pose`  

### Текущая логика AI

Файл `ai/image_processor.py` содержит алгоритм избежания препятствий:
- Если видеопоток будет доступен, AI автоматически:
  - Обнаруживает края и препятствия
  - Разделяет изображение на 3 зоны (левая/центр/правая)
  - Принимает решение о движении:
    - **Центр свободен** → вперёд
    - **Центр заблокирован, левый свободен** → влево
    - **Центр заблокирован, правый свободен** → вправо
    - **Всё заблокировано** → вращение на месте

---

## Скрипты помощи

```bash
# Проверить статус системы
./status.sh

# Тестировать управление дроном
./test_flight.sh

# Просмотреть полные логи
docker compose logs -f

# Остановить систему
docker compose down
```

---

## Примеры использования

### Полёт вперёд-назад

```bash
# Запустить в одном терминале
docker compose up

# В другом терминале
# Вперёд 3 секунды
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: 0.5, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0}' --times 30
"

# Назад 3 секунды
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: -0.5, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0}' --times 30
"
```

### Квадрат

```bash
# Создать скрипт square.sh
#!/bin/bash
source /opt/ros/humble/setup.bash

for i in {1..4}; do
  # Движение вперёд
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: 0.5, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0}' --times 20

  # Поворот на 90 градусов
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: 0, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0.785}' --times 25
done
```

---

## Требования системы

- Docker & Docker Compose
- X11 (для Gazebo GUI)
- ≥4GB RAM
- ≥20GB диск

---

## Поддержка

📖 **Полная документация:** [README.md](README.md)  
📋 **Инструкции:** [INSTRUCTIONS.md](INSTRUCTIONS.md)  
🔧 **Статус системы:** `./status.sh`  

**Система полностью готова к использованию! ✅**

Начните с: `docker compose up --build`
