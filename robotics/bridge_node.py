#!/usr/bin/env python3
import rclpy
from rclpy.node import Node
from geometry_msgs.msg import Twist

class BridgeNode(Node):
    def __init__(self):
        super().__init__('bridge_node')
        self.subscription = self.create_subscription(
            Twist,
            '/ai/cmd_vel',
            self.cmd_vel_callback,
            10)
        self.publisher = self.create_publisher(
            Twist,
            '/mavros/setpoint_velocity/cmd_vel_unstamped',
            10)
        self.get_logger().info('Bridge node started, forwarding /ai/cmd_vel -> /mavros/setpoint_velocity/cmd_vel_unstamped')

    def cmd_vel_callback(self, msg):
        self.publisher.publish(msg)

def main(args=None):
    rclpy.init(args=args)
    node = BridgeNode()
    rclpy.spin(node)
    node.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
