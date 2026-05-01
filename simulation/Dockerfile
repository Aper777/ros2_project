FROM --platform=linux/amd64 osrf/ros:humble-desktop-full

SHELL ["/bin/bash", "-c"]
ENV BASH_ENV=/opt/ros/humble/setup.bash
RUN echo "source /opt/ros/humble/setup.bash" >> /root/.bashrc

RUN apt-get update && apt-get install -y --no-install-recommends \
    git wget python3-pip python3-venv cmake build-essential \
    gazebo libgazebo-dev \
    ros-humble-gazebo-ros-pkgs \
    libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
    libopencv-dev \
    libgz-transport11-dev \
    python3-jinja2 python3-empy \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash px4 && echo "px4:px4" | chpasswd && adduser px4 sudo
WORKDIR /home/px4

RUN pip3 install kconfiglib pyros-genmsg jsonschema future lxml

USER px4
RUN git clone --depth 1 --branch v1.14.0 https://github.com/PX4/PX4-Autopilot.git
WORKDIR /home/px4/PX4-Autopilot

USER root
RUN echo "source /opt/ros/humble/setup.bash" >> /home/px4/.bashrc

USER px4
RUN yes | bash ./Tools/setup/ubuntu.sh --no-nuttx || true
RUN DONT_RUN=1 make px4_sitl gazebo-classic

USER root

RUN mkdir -p /home/px4/.gazebo
COPY ./models/iris_camera /home/px4/.gazebo/models/iris_camera
RUN chown -R px4:px4 /home/px4/.gazebo

ENV GAZEBO_MODEL_PATH=/home/px4/.gazebo/models:${GAZEBO_MODEL_PATH}
ENV PX4_HOME_LAT=47.397742
ENV PX4_HOME_LON=8.545594
ENV PX4_HOME_ALT=488.0
ENV RMW_IMPLEMENTATION=rmw_fastrtps_cpp
ENV LIBGL_ALWAYS_SOFTWARE=1

COPY ./entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh && chown px4:px4 /entrypoint.sh

USER px4
ENTRYPOINT ["/entrypoint.sh"]
