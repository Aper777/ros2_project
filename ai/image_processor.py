#!/usr/bin/env python3
import rclpy
from rclpy.node import Node
from sensor_msgs.msg import Image
from geometry_msgs.msg import Twist
import cv2
from cv_bridge import CvBridge

class ImageProcessor(Node):
    def __init__(self):
        super().__init__('image_processor')
        self.subscription = self.create_subscription(
            Image,
            '/iris_camera/image_raw',
            self.image_callback,
            10)
        self.publisher = self.create_publisher(Twist, '/ai/cmd_vel', 10)
        self.bridge = CvBridge()
        self.get_logger().info('AI image processor started, listening to /iris_camera/image_raw')

    def image_callback(self, msg):
        try:
            cv_image = self.bridge.imgmsg_to_cv2(msg, "bgr8")
        except Exception as e:
            self.get_logger().error(f'CV Bridge error: {e}')
            return

        height, width = cv_image.shape[:2]
        
        # Convert to grayscale for edge detection
        gray = cv2.cvtColor(cv_image, cv2.COLOR_BGR2GRAY)
        
        # Apply Gaussian blur to smooth the image
        blurred = cv2.GaussianBlur(gray, (5, 5), 0)
        
        # Apply edge detection
        edges = cv2.Canny(blurred, 50, 150)
        
        # Divide the image into three regions: left, center, right
        third_width = width // 3
        left_region = edges[:, :third_width]
        center_region = edges[:, third_width:2*third_width]
        right_region = edges[:, 2*third_width:]
        
        # Count edge pixels in each region (lower = obstacle-free)
        left_edges = cv2.countNonZero(left_region)
        center_edges = cv2.countNonZero(center_region)
        right_edges = cv2.countNonZero(right_region)
        
        # Normalize by region size
        region_size = (height * third_width)
        left_obstacle_ratio = left_edges / region_size if region_size > 0 else 0
        center_obstacle_ratio = center_edges / region_size if region_size > 0 else 0
        right_obstacle_ratio = right_edges / region_size if region_size > 0 else 0
        
        # Obstacle detection threshold
        obstacle_threshold = 0.15
        
        cmd = Twist()
        
        # Decision logic for obstacle avoidance
        center_clear = center_obstacle_ratio < obstacle_threshold
        left_clear = left_obstacle_ratio < obstacle_threshold
        right_clear = right_obstacle_ratio < obstacle_threshold
        
        if center_clear:
            # Move forward
            cmd.linear.x = 0.5
            cmd.angular.z = 0.0
            status = "Moving forward"
        elif left_clear:
            # Turn left to avoid obstacle
            cmd.linear.x = 0.2
            cmd.angular.z = 0.3
            status = "Avoiding: turning left"
        elif right_clear:
            # Turn right to avoid obstacle
            cmd.linear.x = 0.2
            cmd.angular.z = -0.3
            status = "Avoiding: turning right"
        else:
            # All directions blocked, rotate in place
            cmd.linear.x = 0.0
            cmd.angular.z = 0.5
            status = "All blocked: rotating"
        
        self.publisher.publish(cmd)
        self.get_logger().info(
            f'Obstacles - Left: {left_obstacle_ratio:.2f}, Center: {center_obstacle_ratio:.2f}, '
            f'Right: {right_obstacle_ratio:.2f} | {status} | '
            f'cmd: linear.x={cmd.linear.x:.2f}, angular.z={cmd.angular.z:.2f}'
        )

def main(args=None):
    rclpy.init(args=args)
    node = ImageProcessor()
    rclpy.spin(node)
    node.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
