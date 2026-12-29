#!/bin/bash
# postav.sh – falošná grafická karta (Vulkan) na skúšky bez karty: hra prejde celou cestou cez Vulkan, nič sa nekreslí, ale
# kopírovanie, pamäť a čakania sú skutočné. Základ je Vulkan-Tools „mock ICD“ (Khronos, Apache 2.0) + mock.patch.
#   MOCK_VRAM_MB=2048   koľko pamäte má karta (viac sa nedá prideliť)      počítadlá: karta/stav.py
D=$(dirname "$(readlink -f "$0")"); C=${KARTA:-/tmp/mock}; mkdir -p $C; cd $C
[ -d Vulkan-Tools ] || { git clone -q https://github.com/KhronosGroup/Vulkan-Tools && git -C Vulkan-Tools checkout -q 4eb1dfe850835bfef494592cea78b4c2da700ef9 && git -C Vulkan-Tools apply $D/mock.patch; }
[ -d Vulkan-Headers ] || { git clone -q https://github.com/KhronosGroup/Vulkan-Headers && git -C Vulkan-Headers checkout -q b32b336a4e540ca06c830c48deee337b6f5bca20; }
g++ -std=c++20 -O1 -fPIC -shared -DVK_USE_PLATFORM_XLIB_KHR -DVK_USE_PLATFORM_XCB_KHR -DVK_ENABLE_BETA_EXTENSIONS -IVulkan-Headers/include -IVulkan-Tools/icd -IVulkan-Tools/icd/generated Vulkan-Tools/icd/mock_icd.cpp -o libmock.so || exit 1
printf '{"file_format_version":"1.0.1","ICD":{"library_path":"%s/libmock.so","api_version":"1.4.300"}}' $C > $C/mock.json
echo "hotovo: VK_ICD_FILENAMES=$C/mock.json"
