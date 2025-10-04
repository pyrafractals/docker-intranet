#!/bin/bash

# This is a script to clean up the results of the basic-setup script.

# Removing containers
echo "* Removing containers..."
sudo docker container rm -f c1 c2 r1

# Cleaning up network namespace links
echo "* Cleaning up network namespace links..."
sudo rm /var/run/netns/$c1_id
sudo rm /var/run/netns/$c2_id
sudo rm /var/run/netns/$r1_id
