FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y \
	curl \
	wget \
	dnsutils \
	net-tools \
	netcat-openbsd \
	inetutils-traceroute \
	nmap \
	ssh \
	inetutils-ping \
	iproute2 \
	iptables \
	tcpdump \
	vim \
    && apt-get autoremove

