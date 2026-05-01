# Инструкции по запуску и использованию

## Быстрый старт (2 минуты)

### 1. Подготовка хоста

```bash
# Разрешить Docker доступ к X11 (если нужен GUI)
xhost +local:docker

# Убедиться, что Docker установлен
docker --version
docker compose --version
```

### 2. Запуск системы

```bash
cd ros2_project
docker compose up --build
```

Система стартует в порядке:
- robotics → MAVROS + Discovery Server
- simulation → PX4 SITL + Gazebo
- ai → Image Processor (готовится к обработке видеопотока)

**Ожидайте 30-60 секунд инициализации.**

### 3. Проверка статуса

В отдельном терминале:

```bash
./status.sh
```

Или вручную:

```bash
docker compose ps
docker compose logs robotics | tail -20
```

## Управление дроном

### Вариант 1: Тестовый скрипт

```bash
./test_flight.sh
```

### Вариант 2: Ручное управление

1. **Движение вперёд:**

```bash
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: 0.5, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0}' --times 10
"
```

2. **Поворот влево:**

```bash
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: 0, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0.5}' --times 10
"
```

3. **Остановка:**

```bash
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic pub /ai/cmd_vel geometry_msgs/Twist \
    'linear: {x: 0, y: 0, z: 0}
     angular: {x: 0, y: 0, z: 0}' --times 1
"
```

## Мониторинг и диагностика

### Просмотр логов

```bash
# Все сервисы
docker compose logs -f

# Конкретный сервис
docker compose logs -f robotics
docker compose logs -f simulation
docker compose logs -f ai

# Последние 50 строк
docker compose logs --tail=50 simulation
```

### Проверка ROS топиков

```bash
# Список всех топиков
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic list
"

# Информация о конкретном топике
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic info /mavros/local_position/pose
"

# Просмотр данных в реальном времени
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 topic echo /mavros/local_position/pose
"
```

### Проверка ROS нодов

```bash
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 node list
"
```

## Остановка системы

```bash
# Остановить все контейнеры
docker compose stop

# Удалить все контейнеры
docker compose down

# Очистить образы
docker compose down --rmi all
```

## Проблемы и решения

### Проблема: Контейнер не запускается

```bash
# Проверить логи
docker compose logs simulation

# Пересобрать контейнеры
docker compose build --no-cache
docker compose up
```

### Проблема: MAVROS не подключается

```bash
# Проверить, работает ли PX4
docker compose exec simulation bash -c "ps aux | grep px4"

# Проверить, прослушивается ли порт
docker compose exec simulation bash -c "netstat -an | grep 14540"
```

### Проблема: Нет видеопотока с камеры

Это известная проблема в текущей конфигурации. Смотрите раздел "Статус проекта" в [README.md](README.md#статус-проекта)

**Временное решение:** Используйте ручное управление через `/ai/cmd_vel` без обработки изображений.

### Проблема: X11/GUI не работает

Если Gazebo не отображается:

```bash
# 1. Убедитесь, что X11 доступен
xhost +local:docker

# 2. Проверьте DISPLAY
echo $DISPLAY

# 3. Используйте headless режим
docker compose logs simulation | grep -i "gzserver\|gazebo"
```

## Продвинутое использование

### Запись и воспроизведение данных

```bash
# Запись topicов в bag файл
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 bag record /mavros/local_position/pose /ai/cmd_vel -o flight_data
"

# Воспроизведение
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 bag play flight_data
"
```

### Визуализация в RViz

```bash
docker compose exec robotics bash -c "
  source /opt/ros/humble/setup.bash
  ros2 launch mavros_extras visualize_marker.launch
"
```

(Требует X11/GUI)

### Запуск собственного узла

1. Создайте скрипт на Python:

```python
#!/usr/bin/env python3
import rclpy
from rclpy.node import Node
from geometry_msgs.msg import Twist

class MyNode(Node):
    def __init__(self):
        super().__init__('my_node')
        self.publisher = self.create_publisher(Twist, '/ai/cmd_vel', 10)
        
    def publish_command(self, x, z):
        msg = Twist()
        msg.linear.x = x
        msg.angular.z = z
        self.publisher.publish(msg)

if __name__ == '__main__':
    rclpy.init()
    node = MyNode()
    node.publish_command(0.5, 0.0)  # Move forward
    rclpy.shutdown()
```

2. Скопируйте в контейнер и запустите:

```bash
docker compose exec robotics python3 my_node.py
```

## Дополнительные ресурсы

- [ROS2 Documentation](https://docs.ros.org)
- [PX4 AutoPilot](https://px4.io)
- [MAVROS](http://wiki.ros.org/mavros)
- [Gazebo Classic](http://gazebosim.org)

## Поддержка

При возникновении проблем:

1. Проверьте логи: `docker compose logs --tail=100 <service_name>`
2. Запустите диагностику: `./status.sh`
3. Убедитесь, что Docker имеет достаточно ресурсов (минимум 4GB RAM)
4. Проверьте наличие дискового пространства (минимум 20GB)
