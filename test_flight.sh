#!/bin/bash

# Test script for drone flight control

set -e

echo "=== ROS2 Drone Flight Test ==="
echo ""
echo "This script tests the drone control system"
echo ""

cd "$(dirname "$0")"

# Check if docker compose is running
echo "Checking if docker compose is running..."
if ! docker compose ps | grep -q "robotics.*Up"; then
    echo "ERROR: robotics container is not running!"
    echo "Start with: docker compose up --build"
    exit 1
fi

echo "✓ System is running"
echo ""

# Function to execute ROS2 commands
ros_cmd() {
    docker compose exec robotics bash -c "source /opt/ros/humble/setup.bash && $1"
}

# Check MAVROS connection
echo "1. Checking MAVROS connection..."
ros_cmd "ros2 topic list" | grep -q mavros && echo "✓ MAVROS is connected" || echo "✗ MAVROS not found"

# Check if bridge node is running  
echo ""
echo "2. Checking Bridge Node..."
ros_cmd "ros2 node list" | grep -q bridge_node && echo "✓ Bridge Node is running" || echo "✗ Bridge Node not found"

# Check MAVROS topics
echo ""
echo "3. Available MAVROS topics:"
ros_cmd "ros2 topic list | grep mavros | head -10"

# Test movement command
echo ""
echo "4. Testing movement command..."
echo "Publishing forward movement (5 seconds)..."
ros_cmd "ros2 topic pub /ai/cmd_vel geometry_msgs/Twist '{linear: {x: 0.5, y: 0, z: 0}, angular: {x: 0, y: 0, z: 0}}' --times 5" &
sleep 6

echo ""
echo "5. Testing rotation command..."
echo "Publishing rotation (5 seconds)..."
ros_cmd "ros2 topic pub /ai/cmd_vel geometry_msgs/Twist '{linear: {x: 0, y: 0, z: 0}, angular: {x: 0, y: 0, z: 0.5}}' --times 5" &
sleep 6

echo ""
echo "=== Test Complete ==="
echo ""
echo "View drone telemetry:"
echo "  docker compose exec robotics bash -c 'source /opt/ros/humble/setup.bash && ros2 topic echo /mavros/local_position/pose'"
echo ""
echo "View all ROS topics:"
echo "  docker compose exec robotics bash -c 'source /opt/ros/humble/setup.bash && ros2 topic list'"
