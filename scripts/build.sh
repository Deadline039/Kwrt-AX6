#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work_root="${WORK_ROOT:-${repo_root}/.work}"
kwrt_dir="${work_root}/kwrt-upstream"
openwrt_dir="${work_root}/openwrt"
op_packages_dir="${work_root}/op-packages"
build_storage="${BUILD_STORAGE:-}"
kwrt_ref="$(tr -d '[:space:]' < "${repo_root}/upstream/KWRT_REF")"
op_packages_ref="$(tr -d '[:space:]' < "${repo_root}/upstream/OP_PACKAGES_REF")"
openwrt_ref="$(tr -d '[:space:]' < "${repo_root}/upstream/OPENWRT_REF")"

##
# @brief 从指定仓库稀疏复制构建所需路径。
# @param $1 分支名或提交号。
# @param $2 Git 仓库地址。
# @param $3... 需要复制的路径。
# @return 成功返回 0，失败返回非零值。
git_clone_path() {
	local ref="$1"
	local remote="$2"
	local temp_dir
	local root_dir="$PWD"
	shift 2
	if [[ "${1:-}" == "mv" ]]; then
		shift
	fi

	temp_dir="$(mktemp -d)"
	git clone --filter=blob:none --sparse "$remote" "$temp_dir"
	git -C "$temp_dir" checkout "$ref"
	git -C "$temp_dir" sparse-checkout init --cone
	git -C "$temp_dir" sparse-checkout set "$@"
	for source_path in "$@"; do
		mkdir -p "${root_dir}/${source_path}"
		cp -Rn "${temp_dir}/${source_path}/." "${root_dir}/${source_path}/"
	done
	rm -rf "$temp_dir"
}

export -f git_clone_path
export REPO_TOKEN="${REPO_TOKEN:-}"
export TARGET="qualcommax_ipq807x"

case "$work_root" in
	"${repo_root}/.work"|/mnt/kwrt-ax6)
		;;
	*)
		echo "错误：拒绝清理未授权的工作目录：${work_root}" >&2
		exit 1
		;;
esac

mkdir -p "$work_root"
rm -rf "$kwrt_dir" "$openwrt_dir" "$op_packages_dir"

git clone https://github.com/kiddin9/Kwrt.git "$kwrt_dir"
git -C "$kwrt_dir" checkout "$kwrt_ref"
git clone --branch openwrt-25.12 https://github.com/openwrt/openwrt.git "$openwrt_dir"
git -C "$openwrt_dir" checkout "$openwrt_ref"
git clone --filter=blob:none https://github.com/kiddin9/op-packages.git "$op_packages_dir"
git -C "$op_packages_dir" checkout "$op_packages_ref"

if [[ -n "$build_storage" ]]; then
	test -d "$build_storage"
	ln -s "$build_storage" "${openwrt_dir}/build_dir"
fi

mkdir -p "${openwrt_dir}/devices/common" "${openwrt_dir}/devices/qualcommax_ipq807x"
cp -R "${kwrt_dir}/devices/common/." "${openwrt_dir}/devices/common/"
cp -R "${kwrt_dir}/devices/qualcommax_ipq807x/." "${openwrt_dir}/devices/qualcommax_ipq807x/"
sed -i "s#https://github.com/kiddin9/op-packages.git;main#file://${op_packages_dir}#" \
	"${openwrt_dir}/devices/common/diy.sh"

cd "$openwrt_dir"
bash devices/common/diy.sh
bash devices/qualcommax_ipq807x/diy.sh

test -d feeds/kiddin9
test -f target/linux/qualcommax/Makefile
grep -q '^KERNEL_PATCHVER:=' target/linux/qualcommax/Makefile
test -f target/linux/generic/kernel-6.12

mkdir -p devices/qualcommax_ipq807x/patches
cp -Rn devices/common/patches/. devices/qualcommax_ipq807x/patches/

imagebuilder_patch="devices/qualcommax_ipq807x/patches/imagebuilder.patch"
if [[ "$(sed -n '3p' "$imagebuilder_patch")" != '@@ -369,14 +369,6 @@ define Image/gzip-ext4-padded-squashfs' ]]; then
	echo "错误：Kwrt imagebuilder.patch 的旧 targz hunk 已变化，请重新适配。" >&2
	exit 1
fi

# 当前 OpenWrt 已为 targz 增加文件系统条件，改由本仓库的适配补丁删除该段。
sed -i '3,17d' "$imagebuilder_patch"

while IFS= read -r patch_file; do
	patch -d . --no-backup-if-mismatch --fuzz=1 -p1 -i "$patch_file"
done < <(find devices/qualcommax_ipq807x/patches -maxdepth 1 -type f -name '*.patch' ! -name '*.revert.patch' ! -name '*.bin.patch' | sort)

while IFS= read -r patch_file; do
	git apply --check "$patch_file"
	git apply "$patch_file"
done < <(find "${repo_root}/patches" -maxdepth 1 -type f -name '*.patch' | sort)

cp devices/common/.config .config
sed -i \
	-e '/^CONFIG_TARGET_MULTI_PROFILE=/d' \
	-e '/^CONFIG_TARGET_ALL_PROFILES=/d' \
	-e '/^CONFIG_ALL_NONSHARED=/d' \
	-e '/^CONFIG_TARGET_DEVICE_qualcommax_ipq807x_DEVICE_/d' \
	.config
cat "${repo_root}/configs/ax6-512m.config" >> .config
printf '%s\n' 'CONFIG_ALL_NONSHARED=n' >> .config

make defconfig
"${repo_root}/scripts/validate-source.sh" "$openwrt_dir"

jobs="${BUILD_JOBS:-$(( $(nproc) + 1 ))}"
make -j"$jobs" || make -j1 V=s

"${repo_root}/scripts/collect-artifacts.sh" "$openwrt_dir" "${repo_root}/artifacts"
