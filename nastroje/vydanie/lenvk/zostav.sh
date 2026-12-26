#!/bin/bash
# lenvk/zostav.sh – postaví medzičlánok pre softvérový Vulkan do /tmp/lenvk (snímky potom berú menej pamäte aj času).
# Použitie: LEN=1 ./snimka.sh … (treba balík libvulkan-dev kvôli hlavičkám; do hry sa nič z tohto nedostane)
D=$(dirname "$(readlink -f "$0")"); mkdir -p /tmp/lenvk; cd /tmp/lenvk
[ -d h/usr/include/vulkan ] || [ -d /usr/include/vulkan ] || { apt-get download libvulkan-dev && dpkg-deb -x libvulkan-dev*.deb h; }
gcc -O2 -shared -fPIC -fvisibility=hidden -Ih/usr/include -o libvulkan.so.1 "$D/lenvk.c" -ldl -lpthread -Wl,-soname,liblenvk.so && echo "hotovo: /tmp/lenvk/libvulkan.so.1"
