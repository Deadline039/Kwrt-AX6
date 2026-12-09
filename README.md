# Kwrt for Redmi AX6 with 512 MiB NAND

这是 Redmi AX6 stock-layout 的专用 Kwrt 构建仓库，目标硬件为 512 MiB、2 KiB page、64 B OOB、128 KiB eraseblock 的 NAND。

## 分区布局

引导区前 10 MiB 保持不变，`rootfs` 从 `0x00a00000` 扩展到 `0x1f040000`：

| 分区 | 起始地址 | 大小 |
| --- | ---: | ---: |
| `rootfs` | `0x00a00000` | `0x1e640000`（486.25 MiB） |
| `rsvd0` | `0x1f040000` | `0x00080000` |

NAND 尾部保留 `0x00f40000`（15.25 MiB），与原 128 MiB 布局的尾部保留量相同。

## 构建内容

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

首次从普通 `redmi,ax6-stock` 固件迁移时建议不保留配置。刷入后设备名变为 `redmi,ax6-stock-512m`，后续只使用本仓库生成的 `sysupgrade.bin`。

不要再刷普通 128 MiB/stock-layout 固件。扩容后的 UBI 可能跨越原 102.25 MiB 边界，普通固件重新把 `rootfs` 识别成旧大小后可能无法挂载，而不只是容量缩小。
