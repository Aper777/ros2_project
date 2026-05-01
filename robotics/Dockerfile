FROM --platform=linux/amd64 osrf/ros:humble-desktop

# Подготовка окружения – на будущие RUN-команды будет автоматически накладываться source
SHELL ["/bin/bash", "-c"]
# Включаем ROS 2 окружение для всех последующих слоёв
RUN echo "source /opt/ros/humble/setup.bash" >> /root/.bashrc
ENV BASH_ENV=/opt/ros/humble/setup.bash

RUN apt-get update && apt-get install -y --no-install-recommends \
    ros-humble-mavros \
    ros-humble-mavros-extras \
    ros-humble-cv-bridge \
    python3-pip \
    geographiclib-tools \
    && rm -rf /var/lib/apt/lists/*

# Теперь ros2 доступен, потому что мы активировали setup
RUN ros2 run mavros install_geographiclib_datasets.sh

RUN apt-get update && apt-get install -y --no-install-recommends \
    ros-humble-rmw-fastrtps-cpp \
    ros-humble-fastrtps \
    fastdds-tools \
    && rm -rf /var/lib/apt/lists/*

ENV RMW_IMPLEMENTATION=rmw_fastrtps_cpp
ENV ROS_DOMAIN_ID=42
ENV ROS_DISCOVERY_SERVER=127.0.0.1:11811

RUN mkdir -p /home/bridge_ws/src
COPY bridge_node.py /home/bridge_ws/src/
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /home/bridge_ws/src/bridge_node.py

ENTRYPOINT ["/entrypoint.sh"]

