#!/usr/bin/env bash

set -euo pipefail

openwrt_dir="${1:?请提供 OpenWrt 源码目录}"
dts_file="${openwrt_dir}/target/linux/qualcommax/files/arch/arm64/boot/dts/qcom/ipq8071-ax6-stock-512m.dts"

test -f "$dts_file"
grep -Fq 'compatible = "redmi,ax6-stock-512m", "qcom,ipq8074";' "$dts_file"
grep -Fq 'reg = <0x00a00000 0x1e640000>;' "$dts_file"
grep -Fq 'reg = <0x1f040000 0x80000>;' "$dts_file"
grep -Fq 'CONFIG_TARGET_DEVICE_qualcommax_ipq807x_DEVICE_redmi_ax6-stock-512m=y' "${openwrt_dir}/.config"

if grep -Fq 'CONFIG_TARGET_ALL_PROFILES=y' "${openwrt_dir}/.config"; then
	echo "错误：配置意外启用了全部设备镜像。" >&2
	exit 1
fi

echo "AX6 512M 源码和分区配置检查通过。"
