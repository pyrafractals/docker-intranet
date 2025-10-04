#!/bin/bash

# This is a script that you can run to create a more involved container network with two routers.
# Make sure to have built your dockerfile before running this.

IMAGE_NAME=ubuntu-netutil

# Create three containers, one for the router and two for testing
echo "* Creating the containers..."
sudo docker run -d -t --net none --name c1 ${IMAGE_NAME} bash
sudo docker run -d -t --net none --name c2 ${IMAGE_NAME} bash
sudo docker run -d -t --net none --name c3 ${IMAGE_NAME} bash
sudo docker run -d -t --net none --name r1 ${IMAGE_NAME} bash
sudo docker run -d -t --net none --name r2 ${IMAGE_NAME} bash

# Get the container id for each container (will be needed later)
echo "* Getting container IDs..."
c1_id=$(sudo docker container ps --format '{{.ID}}' --filter name=c1)
c2_id=$(sudo docker container ps --format '{{.ID}}' --filter name=c2)
c3_id=$(sudo docker container ps --format '{{.ID}}' --filter name=c3)
r1_id=$(sudo docker container ps --format '{{.ID}}' --filter name=r1)
r2_id=$(sudo docker container ps --format '{{.ID}}' --filter name=r2)

# Get the containers pids which will be used to find their network namespace
echo "* Getting container PIDs..."
c1_pid=$(sudo docker container inspect -f '{{.State.Pid}}' ${c1_id})
c2_pid=$(sudo docker container inspect -f '{{.State.Pid}}' ${c2_id})
c3_pid=$(sudo docker container inspect -f '{{.State.Pid}}' ${c3_id})
r1_pid=$(sudo docker container inspect -f '{{.State.Pid}}' ${r1_id})
r2_pid=$(sudo docker container inspect -f '{{.State.Pid}}' ${r2_id})

# Create the /var/run/netns/ path if it doesn't already exist
sudo mkdir -p /var/run/netns/

# Create a soft link to the containers network namespace to /var/run/netns/
echo "* Creating soft links for the container network namespaces..."
sudo ln -sfT /proc/$c1_pid/ns/net /var/run/netns/$c1_id
sudo ln -sfT /proc/$c2_pid/ns/net /var/run/netns/$c2_id
sudo ln -sfT /proc/$c3_pid/ns/net /var/run/netns/$c3_id
sudo ln -sfT /proc/$r1_pid/ns/net /var/run/netns/$r1_id
sudo ln -sfT /proc/$r2_pid/ns/net /var/run/netns/$r2_id

# Creating virtual ethernet devices to connect containers with
echo "* Creating virtual ethernet interfaces..."
sudo ip link add 'c1-eth0' type veth peer name 'r1-eth1'
sudo ip link add 'c2-eth0' type veth peer name 'r1-eth2'
sudo ip link add 'r1-eth0' type veth peer name 'r2-eth0'
sudo ip link add 'c3-eth0' type veth peer name 'r2-eth1'

# Moving the interfaces into their respective container network namespaces and renaming them
echo "* Moving and renaming interfaces..."
sudo ip link set 'c1-eth0' netns $c1_id
sudo ip link set 'c2-eth0' netns $c2_id

sudo ip link set 'r1-eth0' netns $r1_id	
sudo ip link set 'r1-eth1' netns $r1_id
sudo ip link set 'r1-eth2' netns $r1_id

sudo ip link set 'r2-eth0' netns $r2_id
sudo ip link set 'r2-eth1' netns $r2_id

sudo ip link set 'c3-eth0' netns $c3_id

sudo ip netns exec $c1_id ip link set 'c1-eth0' name 'eth0'
sudo ip netns exec $c2_id ip link set 'c2-eth0' name 'eth0'

sudo ip netns exec $r1_id ip link set 'r1-eth0' name 'eth0'
sudo ip netns exec $r1_id ip link set 'r1-eth1' name 'eth1'
sudo ip netns exec $r1_id ip link set 'r1-eth2' name 'eth2'

sudo ip netns exec $r2_id ip link set 'r2-eth0' name 'eth0'
sudo ip netns exec $r2_id ip link set 'r2-eth1' name 'eth1'

sudo ip netns exec $c3_id ip link set 'c3-eth0' name 'eth0'

# Bringing up all the interfaces we created
echo "* Bringing up interfaces..."
sudo ip netns exec $c1_id ip link set 'eth0' up
sudo ip netns exec $c1_id ip link set 'lo' up

sudo ip netns exec $c2_id ip link set 'eth0' up
sudo ip netns exec $c2_id ip link set 'lo' up

sudo ip netns exec $r1_id ip link set 'eth0' up
sudo ip netns exec $r1_id ip link set 'eth1' up
sudo ip netns exec $r1_id ip link set 'eth2' up
sudo ip netns exec $r1_id ip link set 'lo' up

sudo ip netns exec $r2_id ip link set 'eth0' up
sudo ip netns exec $r2_id ip link set 'eth1' up
sudo ip netns exec $r2_id ip link set 'lo' up

sudo ip netns exec $c3_id ip link set 'eth0' up
sudo ip netns exec $c3_id ip link set 'lo' up

# Assigning IP addresses to ethernet interfaces
sudo ip netns exec $c1_id ip addr add 192.168.10.2/24 dev eth0
sudo ip netns exec $c2_id ip addr add 192.168.11.2/24 dev eth0

sudo ip netns exec $r1_id ip addr add 192.168.12.1/24 dev eth0
sudo ip netns exec $r1_id ip addr add 192.168.10.1/24 dev eth1
sudo ip netns exec $r1_id ip addr add 192.168.11.1/24 dev eth2

sudo ip netns exec $r2_id ip addr add 192.168.12.2/24 dev eth0
sudo ip netns exec $r2_id ip addr add 192.168.13.1/24 dev eth1

sudo ip netns exec $c3_id ip addr add 192.168.13.2/24 dev eth0

# Set default gateway for access to the other container via the router
echo "* Setting the routers as gateway"
sudo ip netns exec $c1_id ip route add default via 192.168.10.1 dev eth0
sudo ip netns exec $c2_id ip route add default via 192.168.11.1 dev eth0
sudo ip netns exec $c3_id ip route add default via 192.168.13.1 dev eth0

# Connecting the routers
echo "* Connecting the routers..."
sudo ip netns exec $r1_id ip route add 192.168.13.0/24 via 192.168.12.2 dev eth0

sudo ip netns exec $r2_id ip route add 192.168.10.0/24 via 192.168.12.1 dev eth0
sudo ip netns exec $r2_id ip route add 192.168.11.0/24 via 192.168.12.1 dev eth0


