#!/usr/bin/env bash

set -euo pipefail

openwrt_dir="${1:?请提供 OpenWrt 源码目录}"
dts_file="${openwrt_dir}/target/linux/qualcommax/files/arch/arm64/boot/dts/qcom/ipq8071-ax6-stock-512m.dts"

for expected in \
	'compatible = "redmi,ax6-stock-512m", "qcom,ipq8074";' \
	'reg = <0x00a00000 0x1e640000>;' \
	'reg = <0x1f040000 0x80000>;'; do
	if ! grep -Fq "$expected" "$dts_file"; then
		echo "AX6 DTS 缺少：$expected" >&2
		exit 1
	fi
done

if ! grep -Fq 'CONFIG_TARGET_DEVICE_qualcommax_ipq807x_DEVICE_redmi_ax6-stock-512m=y' "${openwrt_dir}/.config"; then
	echo 'AX6 512M profile 未在 defconfig 中启用，相关配置：' >&2
	grep -E 'TARGET_(qualcommax|DEVICE_qualcommax_ipq807x_DEVICE_redmi_ax6)' "${openwrt_dir}/.config" >&2 || true
	exit 1
fi

for expected in \
	'CONFIG_ATH11K_NSS_SUPPORT=y' \
	'CONFIG_PACKAGE_MAC80211_NSS_SUPPORT=y' \
	'CONFIG_PACKAGE_kmod-qca-nss-drv=y' \
	'CONFIG_ATH11K_MEM_PROFILE_512M=y'; do
	if ! grep -Fq "$expected" "${openwrt_dir}/.config"; then
		echo "AX6 无线加速配置缺少：$expected" >&2
		exit 1
	fi
done

if grep -Fq 'CONFIG_TARGET_ALL_PROFILES=y' "${openwrt_dir}/.config"; then
	echo 'AX6 构建意外启用了全部设备镜像。' >&2
	exit 1
fi

echo "AX6 512M 源码和分区配置检查通过。"
