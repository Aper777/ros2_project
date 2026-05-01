FROM --platform=linux/amd64 osrf/ros:humble-desktop

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3-opencv \
    ros-humble-cv-bridge \
    ros-humble-image-transport \
    && rm -rf /var/lib/apt/lists/*

ENV RMW_IMPLEMENTATION=rmw_fastrtps_cpp
ENV ROS_DOMAIN_ID=42
ENV ROS_DISCOVERY_SERVER=robotics:11811

RUN mkdir -p /home/ai
COPY image_processor.py /home/ai/
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /home/ai/image_processor.py
ENTRYPOINT ["/entrypoint.sh"]
