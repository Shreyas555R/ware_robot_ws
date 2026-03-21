# ware_description Workspace

This workspace contains the `ware_description` ROS 2 Humble package and a one-command simulation runner.

## What to share

Share the whole `amr_ws` folder through git, but do **not** commit generated artifacts:
- `build/`
- `install/`
- `log/`
- `src/ware_description/urdf/robot.urdf`

The included `.gitignore` already excludes those.

## Friend prerequisites

Your friend should have:
- Ubuntu 22.04
- ROS 2 Humble installed
- Gazebo Classic / `gazebo_ros`
- `xacro`
- `colcon`
- `rosdep`

## Clone and run

```bash
git clone <YOUR_REPO_URL> ~/amr_ws
cd ~/amr_ws
source /opt/ros/humble/setup.bash
rosdep install --from-paths src --ignore-src -r -y
./run_ware_sim.sh
```

## Headless run

```bash
cd ~/amr_ws
./run_ware_sim.sh gui:=false verbose:=true
```

## Manual run

```bash
cd ~/amr_ws
source /opt/ros/humble/setup.bash
colcon build --symlink-install --packages-select ware_description
source ~/amr_ws/install/setup.bash
ros2 run xacro xacro ~/amr_ws/src/ware_description/urdf/ware.xacro > ~/amr_ws/src/ware_description/urdf/robot.urdf
ros2 launch ware_description sim.launch.py
```

## Notes

- The package launch already sets the Gazebo model path needed for the robot meshes.
- The simulation runner is `run_ware_sim.sh` in the workspace root.
- The robot package is under `src/ware_description`.
