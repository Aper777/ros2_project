#!/bin/bash
set -e

source /opt/ros/humble/setup.bash

# Wait for discovery server to become available
echo "Waiting for ROS discovery server..."
sleep 3

echo "Starting AI image processor..."
echo "Subscribing to: /iris_camera/image_raw"
echo "Publishing to: /ai/cmd_vel"

python3 /home/ai/image_processor.py
