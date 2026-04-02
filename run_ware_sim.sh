#!/usr/bin/env bash
set -eo pipefail

WS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$WS_DIR/src/ware_description"
XACRO_FILE="$PKG_DIR/urdf/ware.xacro"
URDF_FILE="$PKG_DIR/urdf/robot.urdf"

if [ ! -f "$XACRO_FILE" ]; then
  echo "ware.xacro not found at: $XACRO_FILE" >&2
  exit 1
fi

source /opt/ros/humble/setup.bash
cd "$WS_DIR"
colcon build --symlink-install --packages-select ware_description
source "$WS_DIR/install/setup.bash"
ros2 run xacro xacro "$XACRO_FILE" > "$URDF_FILE"
exec ros2 launch ware_description sim.launch.py "$@"
