#!/usr/bin/env bash

set -euo pipefail

openwrt_dir="${1:?请提供 OpenWrt 源码目录}"
artifact_dir="${2:?请提供产物目录}"
target_dir="${openwrt_dir}/bin/targets/qualcommax/ipq807x"
firmware_pattern='*redmi_ax6-stock-512m*squashfs-sysupgrade.bin'

rm -rf "$artifact_dir"
mkdir -p "$artifact_dir"

firmware_file="$(find "$target_dir" -maxdepth 1 -type f -name "$firmware_pattern" -print -quit)"
if [[ -z "$firmware_file" ]]; then
	echo "错误：没有找到 AX6 512M sysupgrade 固件。" >&2
	exit 1
fi

cp "$firmware_file" "$artifact_dir/"
factory_file="$(find "$target_dir" -maxdepth 1 -type f -name '*redmi_ax6-stock-512m*squashfs-factory.ubi' -print -quit)"
if [[ -z "$factory_file" ]]; then
	echo "错误：没有找到 AX6 512M factory UBI 固件。" >&2
	exit 1
fi
cp "$factory_file" "$artifact_dir/"
cp "${openwrt_dir}/.config" "$artifact_dir/build.config"
cp "${target_dir}/sha256sums" "$artifact_dir/upstream-sha256sums"

if [[ -f "${target_dir}/profiles.json" ]]; then
	cp "${target_dir}/profiles.json" "$artifact_dir/"
fi

if [[ -f "${target_dir}/config.buildinfo" ]]; then
	cp "${target_dir}/config.buildinfo" "$artifact_dir/"
fi

if [[ -f "${target_dir}/feeds.buildinfo" ]]; then
	cp "${target_dir}/feeds.buildinfo" "$artifact_dir/"
fi

if [[ -f "${target_dir}/version.buildinfo" ]]; then
	cp "${target_dir}/version.buildinfo" "$artifact_dir/"
fi

(
	cd "$artifact_dir"
	sha256sum "$(basename "$firmware_file")" "$(basename "$factory_file")" > SHA256SUMS
)

echo "固件产物已保存到 ${artifact_dir}。"
