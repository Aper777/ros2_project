#!/bin/bash

# System status check script

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║        ROS2 PX4 Simulation System Status                       ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

cd "$(dirname "$0")"

# Container status
echo "📦 CONTAINER STATUS"
echo "─────────────────────────────────────────────────────────────────"
docker compose ps --no-trunc | tail -n +2 | while read line; do
    if echo "$line" | grep -q "Up"; then
        echo "✓ $line"
    else
        echo "✗ $line"
    fi
done
echo ""

# ROS Nodes
echo "🤖 ROS2 NODES"
echo "─────────────────────────────────────────────────────────────────"
docker compose exec robotics bash -c "
    source /opt/ros/humble/setup.bash
    echo 'Active nodes:'
    ros2 node list 2>/dev/null | sed 's/^/  /'
" 2>/dev/null
echo ""

# ROS Topics
echo "📡 ROS2 TOPICS"
echo "─────────────────────────────────────────────────────────────────"
echo "MAVROS topics:"
docker compose exec robotics bash -c "
    source /opt/ros/humble/setup.bash
    ros2 topic list 2>/dev/null | grep mavros | head -5 | sed 's/^/  /'
" 2>/dev/null

echo ""
echo "AI topics:"
docker compose exec robotics bash -c "
    source /opt/ros/humble/setup.bash
    ros2 topic list 2>/dev/null | grep ai | sed 's/^/  /'
" 2>/dev/null

echo ""
echo "Camera topics:"
docker compose exec robotics bash -c "
    source /opt/ros/humble/setup.bash
    ros2 topic list 2>/dev/null | grep iris_camera | sed 's/^/  /'
" 2>/dev/null || echo "  (No camera topics found)"

echo ""

# System resources
echo "💾 SYSTEM RESOURCES"
echo "─────────────────────────────────────────────────────────────────"
docker stats --no-stream ros2_project-robotics ros2_project-simulation ros2_project-ai 2>/dev/null || echo "  (Unable to get stats)"

echo ""
echo "═════════════════════════════════════════════════════════════════"
echo "Run './test_flight.sh' to test drone control"
echo "═════════════════════════════════════════════════════════════════"
