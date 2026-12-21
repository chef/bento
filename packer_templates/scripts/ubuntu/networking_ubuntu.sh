#!/bin/sh -eux

ubuntu_version="$(lsb_release -r | awk '{print $2}')";
major_version="$(echo "$ubuntu_version" | awk -F. '{print $1}')";

if [ "$major_version" -ge "18" ]; then
echo "Remove installer generated netplan configs that pin the NIC to its install-time name"
# subiquity/cloud-init write a config that matches the NIC by MAC address and
# renames it (set-name) to its predictable name, which conflicts with the eth0
# config below and makes systemd-networkd-wait-online wait for an eth0 that
# never appears, delaying every boot by 2 minutes.
rm -f /etc/netplan/00-installer-config.yaml /etc/netplan/50-cloud-init.yaml;

echo "Create netplan config for eth0"
cat <<EOF >/etc/netplan/01-netcfg.yaml;
network:
  version: 2
  ethernets:
    eth0:
      dhcp4: true
      dhcp-identifier: mac
EOF
chmod 600 /etc/netplan/01-netcfg.yaml;
else
  # Adding a 2 sec delay to the interface up, to make the dhclient happy
  echo "pre-up sleep 2" >> /etc/network/interfaces;
fi

# Disable Predictable Network Interface names and use eth0
[ -e /etc/network/interfaces ] && sed -i 's/en[[:alnum:]]*/eth0/g' /etc/network/interfaces;
sed -i 's/GRUB_CMDLINE_LINUX="\(.*\)"/GRUB_CMDLINE_LINUX="net.ifnames=0 biosdevname=0 \1"/g' /etc/default/grub;
update-grub;
