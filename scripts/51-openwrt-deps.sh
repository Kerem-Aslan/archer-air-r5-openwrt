#!/bin/bash
# root: OpenWrt build prerequisites
export DEBIAN_FRONTEND=noninteractive
apt-get install -y -qq build-essential clang flex bison g++ gawk gcc-multilib g++-multilib gettext git libncurses-dev \
  libssl-dev python3-setuptools rsync swig unzip zlib1g-dev file wget python3-dev python3-pyelftools libelf-dev >/dev/null 2>&1
echo DEPS_RC=$?
