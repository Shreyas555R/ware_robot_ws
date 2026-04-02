#!/usr/bin/env bash
set -eo pipefail

WS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT=${WARE_GAZEBO_PORT:-$((11345 + (RANDOM % 1000) + 1))}
MASTER_URI=${GAZEBO_MASTER_URI:-http://127.0.0.1:${PORT}}
export GAZEBO_MASTER_URI="$MASTER_URI"

source /opt/ros/humble/setup.bash
cd "$WS"
colcon build --symlink-install --packages-select ware_description >/tmp/ware_check_build.log 2>&1
source "$WS/install/setup.bash"
ros2 run xacro xacro "$WS/src/ware_description/urdf/ware.xacro" > "$WS/src/ware_description/urdf/robot.urdf"

pkill -f 'ros2 launch ware_description sim.launch.py' 2>/dev/null || true
pkill -f 'gzserver /opt/ros/humble/share/gazebo_ros/worlds/empty.world' 2>/dev/null || true
pkill -f 'robot_state_publisher --ros-args' 2>/dev/null || true
sleep 1

RUN_LOG=$(mktemp /tmp/ware_sim_run_XXXX.log)
setsid ros2 launch ware_description sim.launch.py gui:=false verbose:=false >"$RUN_LOG" 2>&1 &
LAUNCH_PID=$!

cleanup() {
  kill -- -"$LAUNCH_PID" 2>/dev/null || true
  sleep 1
  kill -9 -- -"$LAUNCH_PID" 2>/dev/null || true
}
trap cleanup EXIT

wait_for_topic() {
  local topic_name=$1
  local retries=30
  for _ in $(seq 1 $retries); do
    if ros2 topic list | grep -qx "$topic_name"; then
      return 0
    fi
    sleep 1
  done
  return 1
}

read_odom_pose() {
  local retries=10
  local out
  for _ in $(seq 1 $retries); do
    out=$(timeout 5 ros2 topic echo /odom --once 2>/dev/null || true)
    if [ -n "$out" ]; then
      python3 - <<'PYPOSE' "$out"
import math
import re
import sys
text = sys.argv[1]
m = re.search(r'position:\s*x:\s*([-+0-9.eE]+)\s*y:\s*([-+0-9.eE]+)\s*z:\s*([-+0-9.eE]+)\s*orientation:\s*x:\s*([-+0-9.eE]+)\s*y:\s*([-+0-9.eE]+)\s*z:\s*([-+0-9.eE]+)\s*w:\s*([-+0-9.eE]+)', text, re.S)
if not m:
    raise SystemExit(1)
x = float(m.group(1))
y = float(m.group(2))
z = float(m.group(3))
qx = float(m.group(4))
qy = float(m.group(5))
qz = float(m.group(6))
qw = float(m.group(7))
yaw = math.atan2(2.0 * (qw * qz + qx * qy), 1.0 - 2.0 * (qy * qy + qz * qz))
print(f"{x} {y} {z} {yaw}")
PYPOSE
      return 0
    fi
    sleep 0.5
  done
  return 1
}

if ! wait_for_topic /cmd_vel; then
  echo 'FAIL: /cmd_vel topic missing'
  echo 'Launch log:'
  cat "$RUN_LOG"
  exit 1
fi
if ! wait_for_topic /odom; then
  echo 'FAIL: /odom topic missing'
  echo 'Launch log:'
  cat "$RUN_LOG"
  exit 1
fi

POSE0=$(read_odom_pose)
timeout 2 ros2 topic pub -r 10 /cmd_vel geometry_msgs/msg/Twist '{linear: {x: 0.5}, angular: {z: 0.0}}' >/tmp/ware_cmd_fwd.log 2>&1 || true
sleep 1
POSE1=$(read_odom_pose)

timeout 2 ros2 topic pub -r 10 /cmd_vel geometry_msgs/msg/Twist '{linear: {x: 0.0}, angular: {z: 0.6}}' >/tmp/ware_cmd_turn.log 2>&1 || true
sleep 1
POSE2=$(read_odom_pose)

python3 - <<'PYCHECK' "$POSE0" "$POSE1" "$POSE2" "$RUN_LOG"
import math
import re
import sys
from pathlib import Path

def parse_pose(s):
    vals = [float(x) for x in s.strip().split()]
    if len(vals) != 4:
        raise SystemExit(f'FAIL: could not parse odom pose: {s!r}')
    return vals

pose0 = parse_pose(sys.argv[1])
pose1 = parse_pose(sys.argv[2])
pose2 = parse_pose(sys.argv[3])
run_log = Path(sys.argv[4]).read_text(errors='ignore')

issues = []
if re.search(r'Failed to find mesh file|model://ware_description|Entity \[warehouse_robot\] already exists|Unable to start server|EXCEPTION|\[Err\]|Spawn service failed|timed outwaiting for entity to appear', run_log):
    issues.append('runtime log contains Gazebo spawn/resource errors')

forward_dist = math.hypot(pose1[0] - pose0[0], pose1[1] - pose0[1])
turn_amount = abs(pose2[3] - pose1[3])
height_ok = abs(pose2[2]) < 0.2

if forward_dist < 0.02:
    issues.append(f'robot did not move forward enough (distance={forward_dist:.4f} m)')
if turn_amount < 0.05:
    issues.append(f'robot did not rotate enough (delta_yaw={turn_amount:.4f} rad)')
if not height_ok:
    issues.append(f'robot height looks wrong after motion (z={pose2[2]:.4f} m)')

print('Validation summary')
print(f'odom_before: {pose0}')
print(f'odom_after_forward: {pose1}')
print(f'odom_after_turn: {pose2}')
print(f'forward_distance_m: {forward_dist:.4f}')
print(f'yaw_change_rad: {turn_amount:.4f}')
print(f'height_ok: {height_ok}')

if issues:
    print('STATUS: FAIL')
    for issue in issues:
        print(f'- {issue}')
    raise SystemExit(1)
else:
    print('STATUS: PASS')
PYCHECK
