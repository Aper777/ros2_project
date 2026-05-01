#!/bin/bash
set -e

echo "=== Starting simulation entrypoint ==="

source /opt/ros/humble/setup.bash
echo "ROS setup sourced"

source /home/px4/PX4-Autopilot/Tools/simulation/gazebo-classic/setup_gazebo.bash \
       /home/px4/PX4-Autopilot /home/px4/PX4-Autopilot/build/px4_sitl_default
echo "PX4 Gazebo setup sourced"

# Принудительно добавляем пути для Gazebo плагинов
export GAZEBO_PLUGIN_PATH=/opt/ros/humble/lib:/opt/ros/humble/lib/x86_64-linux-gnu:${GAZEBO_PLUGIN_PATH}
export LD_LIBRARY_PATH=/opt/ros/humble/lib:/opt/ros/humble/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH}
echo "GAZEBO_PLUGIN_PATH=$GAZEBO_PLUGIN_PATH"
echo "Added ROS plugins to LD_LIBRARY_PATH"

export PX4_GZ_MODEL=iris_camera

echo "Launching PX4 SITL with iris_camera model..."
echo "Model: $PX4_GZ_MODEL"
echo "Home location: LAT=$PX4_HOME_LAT, LON=$PX4_HOME_LON, ALT=$PX4_HOME_ALT"

make px4_sitl gazebo-classic \
    PX4_GZ_MODEL=iris_camera \
    PX4_HOME_LAT=$PX4_HOME_LAT \
    PX4_HOME_LON=$PX4_HOME_LON \
    PX4_HOME_ALT=$PX4_HOME_ALT
