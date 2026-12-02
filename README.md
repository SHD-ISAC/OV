# 高质量<免费>交流群

[IPQ技术讨论群](https://qm.qq.com/q/v7nMhzB4oU)

# 本地编译器

https://github.com/VIKINGYFY/OWRT-Tools.git

# 自用修改版插件

https://github.com/VIKINGYFY/packages.git

# OpenWRT-CI

官方版：

https://github.com/immortalwrt/immortalwrt.git

自用版：

https://github.com/VIKINGYFY/immortalwrt.git

# U-BOOT

高通版-沉心：

https://github.com/chenxin527/uboot-qsdk12.5-build.git

高通版-小猪：

https://github.com/1980490718/u-boot-2016.git

联发科-全新版：

https://github.com/VIKINGYFY/UBOOT-CI/releases

联发科-官方版：

https://drive.wrt.moe/uboot/mediatek

# 固件简要说明

OV 的默认分支是 `main`。`QCA-OWRT` 计划每天北京时间 05:21 直接编译日常固件，实际开始时间取决于 GitHub 的队列。旧发布和运行记录由 `Auto-Clean` 每天 21:13 独立清理。

- [QCA-OWRT](https://github.com/SHD-ISAC/OV/actions/workflows/QCA-OWRT.yml) 使用固件源码的 `owrt` 分支，日编 AP8220 标准版、360 V6 和改装 AP8220 1G NAND 专版。三款均保留 PPE Hardware QoS，并内置普通 LuCI SQM。
- [QCA-ALL](https://github.com/SHD-ISAC/OV/actions/workflows/QCA-ALL.yml) 仅供手动构建旧源码 `main` 的回退固件，保留原有 SQM 配置。在 **Run workflow** 选择 OV 的 `main` 分支可编译标准 AP8220 和 360 V6；改装 AP8220 选 OV 的 `1` 分支。生成固件时不要勾选「仅输出配置文件」。

所有新构建均内置普通 `luci-app-sqm`、`sqm-scripts` 和 `devlink`。两个 PPE 脚本及原版帮助文件位于 `/usr/lib/sqm/`，在 **网络 → SQM QoS → 队列规则 → 队列设置脚本** 选择。全新安装默认不开启队列；保留配置升级会沿用自己的 SQM 设置。

- `hw_ppe.qos`：由 Qualcomm PPE 硬件限速，可在「PPE Hardware QoS」配置分类优先级。
- `ppe_cake.qos`：PPE 继续路由和 NAT，CPU 上的 CAKE 负责队列。已包含 [PPPoE 控制报文与 IFB 清理修复](https://github.com/tohojo/sqm-scripts/pull/196)。

两个脚本都要选兼容 `qca_ppe` 驱动的**物理 WAN 口**，同一接口一次选一个。其他平台请选择普通 SQM 脚本；旧高通配置仍按原设置选择其软件源提供的 NSS 脚本。仅作 AP 时通常不用开启 SQM。

在 Releases 中按标签区分源码分支和 NAND 规格：原装 AP8220 选 `standard`，使用对应 1G NAND 改装方案的 AP8220 选 `ap8220-1g-nand`。两种镜像不可混刷。

固件信息里的时间为编译开始的时间，方便核对上游源码提交时间。

MEDIATEK系列、QUALCOMMAX系列、ROCKCHIP系列、X86系列。

# 目录简要说明

workflows——自定义CI配置

Scripts——自定义脚本

Config——自定义配置

## Star History

<a href="https://www.star-history.com/?repos=vikingyfy%2Fopenwrt-ci&type=date&legend=top-left">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/chart?repos=vikingyfy/openwrt-ci&type=date&theme=dark&legend=top-left" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/chart?repos=vikingyfy/openwrt-ci&type=date&legend=top-left" />
   <img alt="Star History Chart" src="https://api.star-history.com/chart?repos=vikingyfy/openwrt-ci&type=date&legend=top-left" />
 </picture>
</a>
