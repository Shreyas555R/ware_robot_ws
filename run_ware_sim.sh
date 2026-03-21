#!/usr/bin/env bash
set -eo pipefail

source /opt/ros/humble/setup.bash
cd /home/shreyas/amr_ws
colcon build --symlink-install --packages-select ware_description
source /home/shreyas/amr_ws/install/setup.bash
set -u
ros2 run xacro xacro /home/shreyas/amr_ws/src/ware_description/urdf/ware.xacro > /home/shreyas/amr_ws/src/ware_description/urdf/robot.urdf
exec ros2 launch ware_description sim.launch.py "$@"
