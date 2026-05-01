#!/bin/bash

# Script to test ROS2 system connectivity and status

echo "=== ROS2 System Test ==="
echo ""

# Function to test inside a container
test_container() {
    local service=$1
    echo "Testing $service container:"
    docker compose exec $service bash -c "
        source /opt/ros/humble/setup.bash
        echo '  ROS_DISCOVERY_SERVER:' \$ROS_DISCOVERY_SERVER
        echo '  ROS_DOMAIN_ID:' \$ROS_DOMAIN_ID
        echo '  Topics:'
        ros2 topic list 2>&1 | sed 's/^/    /'
        echo '  Nodes:'
        ros2 node list 2>&1 | sed 's/^/    /'
    " 2>&1
    echo ""
}

# Test each service
echo "--- Robotics Container ---"
test_container robotics

echo "--- AI Container ---"
test_container ai

echo "--- Simulation Container ---"
docker compose exec simulation bash -c "
    source /opt/ros/humble/setup.bash
    echo 'PX4 Process Status:'
    ps aux | grep -E 'px4|gzserver' | grep -v grep | wc -l
    echo 'processes found'
" 2>&1

echo ""
echo "=== System Status ==="
docker compose ps
