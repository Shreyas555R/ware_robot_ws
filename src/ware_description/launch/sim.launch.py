import os
import tempfile
from pathlib import Path

import xacro
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, IncludeLaunchDescription, SetEnvironmentVariable, TimerAction
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node


SPAWN_Z = '0.05'


def generate_launch_description():
    pkg_share = Path(get_package_share_directory('ware_description'))
    gazebo_ros_share = Path(get_package_share_directory('gazebo_ros'))
    xacro_file = pkg_share / 'urdf' / 'ware.xacro'

    robot_description_config = xacro.process_file(str(xacro_file))
    robot_xml = robot_description_config.toxml()
    robot_description = {'robot_description': robot_xml}

    temp_urdf = Path(tempfile.gettempdir()) / 'ware_sim_launch_robot.urdf'
    temp_urdf.write_text(robot_xml)

    gazebo_model_root = str(pkg_share.parent)
    existing_model_path = os.environ.get('GAZEBO_MODEL_PATH', '')
    gazebo_model_path = gazebo_model_root
    if existing_model_path:
        gazebo_model_path = os.pathsep.join([gazebo_model_root, existing_model_path])

    gui = LaunchConfiguration('gui')
    verbose = LaunchConfiguration('verbose')

    return LaunchDescription([
        DeclareLaunchArgument('gui', default_value='true'),
        DeclareLaunchArgument('verbose', default_value='false'),
        SetEnvironmentVariable('GAZEBO_MODEL_PATH', gazebo_model_path),
        SetEnvironmentVariable('GAZEBO_MODEL_DATABASE_URI', ''),
        IncludeLaunchDescription(
            PythonLaunchDescriptionSource(
                str(gazebo_ros_share / 'launch' / 'gazebo.launch.py')
            ),
            launch_arguments={
                'gui': gui,
                'verbose': verbose,
            }.items(),
        ),
        Node(
            package='robot_state_publisher',
            executable='robot_state_publisher',
            name='robot_state_publisher',
            output='screen',
            parameters=[robot_description],
        ),
        TimerAction(
            period=5.0,
            actions=[
                Node(
                    package='gazebo_ros',
                    executable='spawn_entity.py',
                    arguments=[
                        '-file',
                        str(temp_urdf),
                        '-entity',
                        'warehouse_robot',
                        '-timeout',
                        '120',
                        '-x',
                        '0.0',
                        '-y',
                        '0.0',
                        '-z',
                        SPAWN_Z,
                        '-Y',
                        '0.0',
                    ],
                    output='screen',
                )
            ],
        ),
    ])
