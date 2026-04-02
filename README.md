# ware_description

ROS 2 Humble workspace for visualizing and simulating the `ware_description` robot in Gazebo Classic.

## Requirements

- Ubuntu 22.04
- ROS 2 Humble
- Gazebo Classic with `gazebo_ros`
- `colcon`
- `rosdep`
- `xacro`

## Quick start

```bash
git clone <repo-url> ~/amr_ws
cd ~/amr_ws
source /opt/ros/humble/setup.bash
rosdep install --from-paths src --ignore-src -r -y
./run_ware_sim.sh
```

That command builds the package, regenerates the URDF from Xacro, and launches Gazebo with the robot spawned into the default world.

## Drive the robot

Open a second terminal after the simulator is running:

```bash
cd ~/amr_ws
./run_ware_teleop.sh
```

Useful keys:

- `i` forward
- `,` backward
- `j` turn left
- `l` turn right
- `k` stop

## Validation

To run a headless smoke test:

```bash
cd ~/amr_ws
./check_ware_sim.sh
```

The validator rebuilds the package, launches Gazebo headless, checks that the robot spawns cleanly, and verifies that `/cmd_vel` changes the robot pose.

## Workspace layout

- `src/ware_description`: ROS 2 package with meshes, URDF/Xacro, and launch files
- `run_ware_sim.sh`: build and launch helper
- `run_ware_teleop.sh`: keyboard teleop helper
- `check_ware_sim.sh`: automated validation script
