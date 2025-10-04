#!/bin/bash

# This is a script that you can run to create a basic isolated container network.
# Make sure to have built your dockerfile before running this.

IMAGE_NAME=ubuntu-netutil

# Create three containers, one for the router and two for testing
echo "* Creating the containers..."
sudo docker run -d -t --net none --name c1 ${IMAGE_NAME} bash
sudo docker run -d -t --net none --name c2 ${IMAGE_NAME} bash
sudo docker run -d -t --net none --name r1 ${IMAGE_NAME} bash

# Get the container id for each container (will be needed later)
echo "* Getting container IDs..."
c1_id=$(sudo docker container ps --format '{{.ID}}' --filter name=c1)
c2_id=$(sudo docker container ps --format '{{.ID}}' --filter name=c2)
r1_id=$(sudo docker container ps --format '{{.ID}}' --filter name=r1)

# Get the containers pids which will be used to find their network namespace
echo "* Getting container PIDs..."
c1_pid=$(sudo docker container inspect -f '{{.State.Pid}}' ${c1_id})
c2_pid=$(sudo docker container inspect -f '{{.State.Pid}}' ${c2_id})
r1_pid=$(sudo docker container inspect -f '{{.State.Pid}}' ${r1_id})

# Create the /var/run/netns/ path if it doesn't already exist
sudo mkdir -p /var/run/netns/

# Create a soft link to the containers network namespace to /var/run/netns/
echo "* Creating soft links for the container network namespaces..."
sudo ln -sfT /proc/$c1_pid/ns/net /var/run/netns/$c1_id
sudo ln -sfT /proc/$r1_pid/ns/net /var/run/netns/$r1_id
sudo ln -sfT /proc/$c2_pid/ns/net /var/run/netns/$c2_id

# Creating virtual ethernet devices to connect containers with
echo "* Creating virtual ethernet interfaces..."
sudo ip link add 'c1-eth0' type veth peer name 'r1-eth0'
sudo ip link add 'c2-eth0' type veth peer name 'r1-eth1'

# Moving the interfaces into their respective container network namespaces and renaming them
echo "* Moving and renaming interfaces..."
sudo ip link set 'c1-eth0' netns $c1_id
sudo ip link set 'c2-eth0' netns $c2_id
sudo ip link set 'r1-eth0' netns $r1_id
sudo ip link set 'r1-eth1' netns $r1_id
sudo ip netns exec $c1_id ip link set 'c1-eth0' name 'eth0'
sudo ip netns exec $c2_id ip link set 'c2-eth0' name 'eth0'
sudo ip netns exec $r1_id ip link set 'r1-eth0' name 'eth0'
sudo ip netns exec $r1_id ip link set 'r1-eth1' name 'eth1'

# Bringing up all the interfaces we created
echo "* Bringing up interfaces..."
sudo ip netns exec $c1_id ip link set 'eth0' up
sudo ip netns exec $c1_id ip link set 'lo' up
sudo ip netns exec $r1_id ip link set 'eth0' up
sudo ip netns exec $r1_id ip link set 'eth1' up
sudo ip netns exec $r1_id ip link set 'lo' up
sudo ip netns exec $c2_id ip link set 'eth0' up
sudo ip netns exec $c2_id ip link set 'lo' up

# Set IP addresses to ethernet interfaces
echo "* Assigning IP addresses..."
sudo ip netns exec $c1_id ip addr add 192.168.10.2/24 dev eth0
sudo ip netns exec $r1_id ip addr add 192.168.10.1/24 dev eth0
sudo ip netns exec $r1_id ip addr add 192.168.11.1/24 dev eth1
sudo ip netns exec $c2_id ip addr add 192.168.11.2/24 dev eth0

# Set default gateway for access to the other container via the router
echo "* Setting the router as gateway"
sudo ip netns exec $c1_id ip route add default via 192.168.10.1 dev eth0
sudo ip netns exec $c2_id ip route add default via 192.168.11.1 dev eth0


