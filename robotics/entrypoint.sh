#!/bin/bash
set -e

source /opt/ros/humble/setup.bash

# Start Fast DDS Discovery Server
echo "Starting Fast DDS Discovery Server on port 11811..."
fast-discovery-server -i 0 -l 0.0.0.0 -p 11811 &
DISCOVERY_PID=$!
sleep 2

# Launch MAVROS connecting to simulation container's PX4 SITL (UDP port 14540)
echo "Launching MAVROS... connecting to simulation:14540"
ros2 launch mavros apm.launch fcu_url:=udp://@simulation:14540 &
MAVROS_PID=$!

# Wait for MAVROS to initialize (max 20 seconds)
echo "Waiting for MAVROS to be ready..."
for i in {1..40}; do
    if source /opt/ros/humble/setup.bash && ros2 topic list 2>/dev/null | grep -q "mavros"; then
        echo "MAVROS is ready ($(($i * 500))ms)"
        break
    fi
    sleep 0.5
done

sleep 3

# Run the bridge node (which subscribes to /ai/cmd_vel and republishes to /mavros/setpoint_velocity/cmd_vel_unstamped)
echo "Starting bridge node..."
python3 /home/bridge_ws/src/bridge_node.py

# Keep the processes alive
wait $DISCOVERY_PID $MAVROS_PID
