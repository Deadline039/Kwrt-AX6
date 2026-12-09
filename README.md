# Kwrt for Redmi AX6 with 512 MiB NAND

这是 Redmi AX6 的自定义 Kwrt 构建仓库，目标硬件为 512 MiB、2 KiB page、64 B OOB、128 KiB eraseblock 的 NAND。

> **扩容结论：只为使用 512 MiB NAND 容量时，不需要编译本仓库的专用固件。**
> 2026-12-10 已在原版 Kwrt 的 `redmi_ax6-stock` 固件上验证：修正 NAND 中两份 MIBIB 分区表后，`rootfs` 为 486.25 MiB，overlay 为 374.9 MiB。原版固件可以使用扩容后的分区。

## 已验证的分区布局

引导区前 10 MiB 保持不变，`rootfs` 从 `0x00a00000` 扩展到 `0x1f040000`：

| 分区 | 起始地址 | 大小 |
| --- | ---: | ---: |
| `rootfs` | `0x00a00000` | `0x1e640000`（486.25 MiB） |
| `rsvd0` | `0x1f040000` | `0x00080000` |

NAND 尾部保留 `0x00f40000`（15.25 MiB），与原 128 MiB 布局的尾部保留量相同。

## 可选的自定义构建

- 使用固定版本的 `kiddin9/Kwrt` common 配置、补丁和软件包选择。
- `kiddin9/op-packages` 按 Kwrt 原流程从 `main` feed 安装。
- 使用 OpenWrt `openwrt-25.12` 作为基础源码。
- IPQ807x、NSS、无线驱动和设备源码继续由 Kwrt 配方从 LiBwrt 等上游拉取。
- 沿用 Kwrt 官方软件包、LiBwrt 的 ath11k NSS 无线驱动和 512M 内存档位，只构建 `redmi_ax6-stock-512m` 设备镜像；Artifacts 收集其 factory UBI 与 sysupgrade 镜像。
- CI 会严格检查自定义补丁，并验证最终 DTB 中的 512 MiB 分区。

## 编译

在 GitHub 的 **Actions → Build Kwrt AX6 512M → Run workflow** 手动运行。成功后从该次运行的 Artifacts 下载 `kwrt-redmi-ax6-stock-512m`。

本地也可以执行：

```bash
./scripts/build.sh
```

## 升级注意事项

只为扩容 NAND 时，可继续使用原版 `redmi_ax6-stock` 固件；关键是 MIBIB 的主、副两份分区表都采用 512 MiB 布局，且首次刷机前清除整个新 `rootfs` 范围内的旧 UBI 数据。只修改 DTS 或只修改 MIBIB 的第一份分区表不能完成这一步。

本仓库固件使用独立的 `redmi,ax6-stock-512m` 设备名和固定分区 DTS，仅在需要这套自定义构建时使用。已验证原版 Kwrt 在双副本 MIBIB 生效后也能识别完整容量；此前“不要再刷普通 stock-layout 固件”的提示不正确。
