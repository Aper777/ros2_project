# ROS2 PX4 Simulation Project

## Обзор
Проект содержит Docker-окружение для запуска ROS2, PX4 SITL и AI-узла в трёх контейнерах:

- `robotics` - ROS2-сервер, Fast DDS discovery server, MAVROS и мост между `/ai/cmd_vel` и `/mavros/setpoint_velocity/cmd_vel_unstamped`
- `simulation` - PX4 SITL + Gazebo Classic, симуляция дрона Iris с камерой (iris_camera)
- `ai` - процессор изображений, который читает `/iris_camera/image_raw`, обнаруживает препятствия и публикует команды движения в `/ai/cmd_vel`

## Архитектура системы

```
┌─────────────────────────────────────────────────────────────┐
│ Docker Compose Network (drone_net)                          │
│                                                             │
│  ┌──────────────────┐      ┌──────────────────┐             │
│  │   simulation     │      │   robotics       │             │
│  │ ┌──────────────┐ │      │ ┌──────────────┐ │             │
│  │ │ PX4 SITL     │ │      │ │ MAVROS       │ │             │
│  │ │ Gazebo       │─┼─────→│ │ Bridge Node  │ │             │
│  │ │ iris_camera  │ │ UDP  │ │ FastDDS      │ │             │
│  │ │              │ │14540 │ │              │ │             │
│  │ └──────────────┘ │      │ └──────────────┘ │             │
│  │       │          │      │        │         │             │
│  │       v          │      │        v         │             │
│  │  /iris_camera/   │      │  /mavros/..     │             │
│  │  image_raw       │      │  /ai/cmd_vel    │             │
│  │  (30 FPS, 640x480)       │                 │             │
│  │                  │      │                 │             │
│  └──────────────────┘      └──────────────────┘             │
│           │                         │                       │
│           └─────────────────────────┘                       │
│                      ROS Topics                             │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐   │
│  │          ai (Image Processor)                        │   │
│  │  ┌──────────────────────────────────────────────┐    │   │
│  │  │ Subscribe: /iris_camera/image_raw           │    │   │
│  │  │ Process: Edge detection + Obstacle avoidance│    │   │
│  │  │ Publish: /ai/cmd_vel                        │    │   │
│  │  └──────────────────────────────────────────────┘    │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## Структура

- `docker-compose.yml` - описывает три сервиса и сеть `drone_net`
- `robotics/Dockerfile` - создаёт ROS2-контейнер с MAVROS и Fast DDS discovery server
- `robotics/entrypoint.sh` - запускает discovery server, MAVROS и `bridge_node.py`
- `robotics/bridge_node.py` - проброс команд от AI к MAVROS для управления дроном
- `simulation/Dockerfile` - собирает контейнер с PX4 SITL и Gazebo Classic
- `simulation/entrypoint.sh` - запускает PX4 SITL с моделью iris_camera
- `simulation/models/iris_camera/` - SDF-модель дрона Iris с фронтальной RGB-камерой
- `ai/Dockerfile` - создаёт ROS2-контейнер для AI-узла
- `ai/entrypoint.sh` - запускает `image_processor.py`
- `ai/image_processor.py` - основной узел обнаружения препятствий и управления

## Логика работы AI-узла

`image_processor.py` реализует простой алгоритм избежания препятствий:

1. **Получение изображения** - подписывается на `/iris_camera/image_raw` (30 FPS, 640×480)
2. **Обработка:**
   - Преобразование в полутоновое изображение
   - Применение размытия Гаусса для сглаживания
   - Обнаружение краёв фильтром Canny (указывают на препятствия)
3. **Анализ трёх регионов:**
   - Левый: пиксели краёв в левой трети изображения
   - Центральный: пиксели краёв в центральной трети
   - Правый: пиксели краёв в правой трети
4. **Принятие решения:**
   - **Центр свободен** → движение вперёд (linear.x = 0.5 м/с)
   - **Центр заблокирован, левый свободен** → поворот влево + медленный ход (angular.z = 0.3 рад/с)
   - **Центр заблокирован, правый свободен** → поворот вправо + медленный ход (angular.z = -0.3 рад/с)
   - **Всё заблокировано** → вращение на месте (angular.z = 0.5 рад/с)
5. **Публикация команды** - отправляет `Twist` в `/ai/cmd_vel` для управления дроном

## Запуск

### Подготовка

Убедитесь, что на хосте разрешён доступ Docker-контейнеров к X11:

```bash
xhost +local:docker
```

### Старт системы

```bash
docker compose up --build
```

Контейнеры запустятся в порядке:
1. `robotics` - инициализирует Discovery Server и MAVROS
2. `simulation` - запускает Gazebo с PX4 SITL
3. `ai` - начинает обработку видеопотока

### Монитор работы

В отдельном терминале:

```bash
docker compose logs -f ai
docker compose logs -f robotics
docker compose logs -f simulation
```

### Остановка

```bash
docker compose down
```

## Статус проекта

✅ **Рабочие компоненты:**
- Docker контейнеры собираются и запускаются без ошибок
- PX4 SITL инициализируется в Gazebo Classic
- MAVROS успешно подключается к PX4
- Fast DDS Discovery Server работает и обеспечивает обмен между контейнерами
- Bridge Node успешно проксирует команды между AI и MAVROS
- Система готова к управлению дроном через топик `/ai/cmd_vel`

⚠️ **Известные проблемы:**
- Плагин камеры Gazebo ROS не публикует топик `/iris_camera/image_raw` в текущей конфигурации
- Это может быть связано с совместимостью версий Gazebo Classic 11 и ROS2 Humble
- AI-нода инициализируется, но не получает данные с камеры

## Рекомендации по исправлению

### Вариант 1: Использование альтернативного источника видео
Можно использовать простой публикатор для тестирования:

```bash
docker compose exec simulation bash -c "
  source /opt/ros/humble/setup.bash
  # Запустить простой издатель тестовых кадров
  python3 -c \"...\"
"
```

### Вариант 2: Проверка и переустановка плагинов Gazebo ROS
```bash
docker compose exec simulation bash -c "
  sudo apt-get update
  sudo apt-get install ros-humble-gazebo-ros-pkgs ros-humble-gazebo-ros-plugins
"
```

### Вариант 3: Использование Gazebo без GUI (headless)
Если проблема в X11/GUI, можно запустить Gazebo в headless режиме:

```yaml
# Добавить в docker-compose.yml для simulation:
environment:
  - DISPLAY=
  - QT_QPA_PLATFORM=offscreen
```

## Текущее состояние проекта в боевых условиях

### Запуск системы

```bash
xhost +local:docker  # Разрешить Docker доступ к X11
docker compose up --build
```

### Работающие возможности

1. **Управление дроном:**
   ```bash
   docker compose exec ai bash -c "
     source /opt/ros/humble/setup.bash
     ros2 topic pub /ai/cmd_vel geometry_msgs/Twist '
       linear: {x: 0.5, y: 0, z: 0}
       angular: {x: 0, y: 0, z: 0}
     ' -1
   "
   ```

2. **Мониторинг статуса дрона:**
   ```bash
   docker compose exec robotics bash -c "
     source /opt/ros/humble/setup.bash
     ros2 topic echo /mavros/local_position/pose
   "
   ```

3. **Просмотр всех активных топиков:**
   ```bash
   docker compose exec robotics bash -c "
     source /opt/ros/humble/setup.bash
     ros2 topic list
   "
   ```

## ROS Topics

### Основные топики

| Топик | Тип | Источник | Назначение |
|-------|-----|---------|-----------|
| `/iris_camera/image_raw` | `sensor_msgs::Image` | simulation (Gazebo) | Raw RGB-изображение с камеры дрона |
| `/iris_camera/camera_info` | `sensor_msgs::CameraInfo` | simulation (Gazebo) | Параметры калибровки камеры |
| `/ai/cmd_vel` | `geometry_msgs::Twist` | ai (image_processor) | Команды скорости от AI-узла |
| `/mavros/setpoint_velocity/cmd_vel_unstamped` | `geometry_msgs::Twist` | robotics (bridge_node) | Команды скорости для MAVROS |
| `/mavros/local_position/pose` | `geometry_msgs::PoseStamped` | robotics (MAVROS) | Локальная позиция дрона |

### Discovery Server

- **Адрес:** `robotics:11811` (Fast DDS Discovery Server)
- **Использует:** ROS Domain ID 42
- **Для ai:** `ROS_DISCOVERY_SERVER=robotics:11811`

## Требования

- Docker и Docker Compose
- X11-сервер (для Gazebo GUI)
- ~20GB дискового пространства (для PX4-Autopilot сборки)
- 4GB+ оперативной памяти для контейнеров

## Дальнейшие улучшения

1. **Повышение точности обнаружения:**
   - Использование глубины (если добавить depth-камеру)
   - Machine Learning для классификации препятствий

2. **Интеллектуальная навигация:**
   - Алгоритм A* для поиска оптимального маршрута
   - Сохранение карты препятствий

3. **Стабилизация полёта:**
   - PID-контроллер для стабилизации высоты и курса
   - Предотвращение колебаний

4. **Добавление препятствий в симуляцию:**
   - Создание Gazebo-моделей препятствий
   - Динамическое размещение объектов

5. **Телеметрия и логирование:**
   - Запись маршрутов полёта
   - Визуализация в RViz

