# 暮港 / Harbourlight

在黄昏的香港漫游。你可以搭叮叮车从石塘咀去跑马地，出港铁站逛元朗的街铺，或从赤鱲角起飞，坐在窗边看海岸线一路延伸到维港。

**[下载 Windows x64 试玩版 · 0.9.9.1 · 1.99 GiB](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-Windows-x64.7z)**　·　[发行说明](https://github.com/LysanderPhong/Harbourlight/releases/tag/v0.9.9.1)　·　[SHA-256 校验值](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/SHA256SUMS.txt)

![黄昏的维多利亚港，隔海望向中环天际线](docs/victoria-harbour-dusk.png)

### 从香港街头到维港上空

以下画面均取自 0.9.9.1 Windows 试玩版。点击图片可看原图。

| [![香港街头的双层电车](docs/hong-kong-tram.png)](docs/hong-kong-tram.png) | [![中环海滨摩天轮与夕阳](docs/central-wheel.png)](docs/central-wheel.png) |
|:---:|:---:|
| 香港街景 · 双层电车 | 中环海滨 · 黄昏 |

![香港国际机场一号客运大楼，值机柜台与离港航班显示屏](docs/terminal-one.png)

| [![国泰航空 CX 105 飞越香港岛](docs/cathay-cx105.png)](docs/cathay-cx105.png) | [![中华航空 CI 904 飞越维港](docs/china-airlines-ci904.png)](docs/china-airlines-ci904.png) |
|:---:|:---:|
| 国泰航空 · CX 105 | 中华航空（华航）· CI 904 |

## 开始游玩

**单人离线游玩，只需下载上面的一个 .7z 文件。** 无需登录 GitHub，也无需安装 Godot 或 Python。

1. 预留约 6 GB 空间，用 [7-Zip](https://www.7-zip.org/) 将整个压缩包解压到新文件夹。
2. 双击解压后的 `Harbourlight.exe`，在标题画面按回车。请将 `Harbourlight.pck`、`Licenses` 和 `LocalPA` 留在程序旁边。
3. 按 **F1** 查看操作，**Esc** 暂停或调整画质，**F11** 切换全屏。首次进入大型室内场景时，加载和编译材质可能需要一点时间。

更新版本时可以保留旧游戏文件夹。存档和设置位于 `%APPDATA%\Harbourlight090Citywalk`，与解压目录分开保存。

## 第一次去哪儿？

### 坐电车看街景

在街上按 **U** 打开电车线路图，选好起终点后按回车前往车站。可以试试从石塘咀到跑马地，在西港城从 T4 换乘 T2。想沿途拍照时，按 **F2** 查看取景点，**F4** 切换光照，**F12** 拍照。

### 从机场飞往维港

在机场选好航班，按 **F3** 前往本班登机口。想体验值机可以先去柜台，也可以直接登机。

| 想体验的路线 | 怎么走 |
| --- | --- |
| 近机位登机 | 选 **国泰航空 CX 105**，沿廊桥走进 A350-900，或在入口按 **E** 快速进舱。 |
| 接驳巴士 | 选 **5J 115**，到 521 号候车点按 **E** 上车。到站后按 **E** 下车，沿登机梯走到平台，再按 **E** 进舱。 |
| 宽体客舱 | 选 **中华航空（华航）CI 904**，登上 A350-900，走进双通道客舱，试试不同排的窗景。 |

进舱后按 **E** 起飞。在座位区起飞会就近入座，在舱门附近起飞则从机外跟拍开始。想看窗外，优先试试 **A** 或 **K** 座。部分座位会正对隔板、机翼或放下的遮光板。

| 飞行中 | 操作 |
| --- | --- |
| 进入客舱或回到机外 | **E** |
| 前后换排、左右换座 | **WASD** 或方向键，**Page Up / Page Down** 一次换五排 |
| 转头、调整视野或距离、回正 | 移动鼠标、滚轮、**R** 或鼠标中键 |
| 切换第一和第三人称 | 客舱内按 **V** 或 **C** |
| 隐藏界面、切换广播 | **H** 隐藏或恢复界面，**P** 静音或恢复广播 |
| 加速、跳阶段、返回机场 | 按住 **Shift** 临时加速，**T** 调倍速，空格跳到下一阶段，**Q** 返回 |

第三人称靠近舱壁、隔板或头枕时，镜头会自动收近，人物可能暂时隐藏。转向空间较大的方向即可恢复。

## 开发与贡献

日常开发从最新的 `main` 创建分支，验证后提交 PR。要复现本次发行，请检出 [v0.9.9.1](https://github.com/LysanderPhong/Harbourlight/tree/v0.9.9.1)。开发环境使用 **Godot 4.7.2** 和 **Python 3.10+**。

### 运行完整游戏

仓库包含脚本、场景、着色器和部分基础资源。另下载 [Assets.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-Assets.zip) 和 [World.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-World.zip)，保留原文件名，将两个压缩包放在同一目录。

在仓库根目录运行以下命令。将 `Downloads` 换成压缩包所在目录，确保 `godot` 指向对应版本的可执行文件。

~~~sh
python tools/restore_assets.py Downloads
godot --headless --path game --import
godot --path game
~~~

还原脚本会校验 SHA-256 并跳过已有文件。切换资源版本时建议使用干净的工作目录。开发版默认使用内置三语广播，Windows 试玩包另附 `LocalPA` 录音片段。

### 单独运行电车规划器

只修改电车路线或换乘逻辑时，可以跳过两个大型资源包。预览直接读取游戏脚本，在 `.build/tram` 生成临时工程。请修改仓库里的源文件。

~~~sh
python tools/preview.py
python tools/preview.py --test
~~~

如果 Godot 不在 PATH 中，请通过 `--godot` 指定可执行文件路径。

<details>
<summary>查看电车规划器与操作</summary>

![石塘咀至跑马地的换乘示例](docs/tram.png)

点击地图或右侧列表选站，Tab 切换起终点，X 对调，方向键筛选线路和车站，Enter 放大行程，Esc 退出。

</details>

[贡献指南](CONTRIBUTING.md) · [游戏脚本](game/scripts) · [着色器](game/shaders) · [开发工具](tools)

## 数据与许可

- 地图数据 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)，原始摘录来自 [Geofabrik](https://download.geofabrik.de/asia/china/hong-kong.html)。公开地理数据按 [ODbL 1.0](licenses/ODbL-1.0.txt) 提供。[MapData.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-MapData.zip) 含地图摘录和提取工具，运行游戏无需下载。
- 电车线路参考香港电车的[东行](https://hktramways.com/images/googleMap/HK-tram-route-map-EB.pdf)与[西行](https://hktramways.com/images/googleMap/HK-tram-route-map-WB.pdf)路线图。游戏中的地理、班次和航线经过调整，请勿用于现实出行。
- 字体由 [Noto Sans CJK](licenses/NotoSansCJK-OFL.txt) 与 [Noto Serif CJK](licenses/NotoSerifCJK-OFL.txt) 裁剪、改名，© Adobe，采用 [SIL OFL 1.1](licenses/OFL.txt)。另见 [Godot 许可](licenses/Godot-Licenses.txt)和[第三方资料](licenses)。
- [外置广播片段来源](licenses/Broadcast-Sources.txt)已列明，公开再分发授权尚未核实。移走 `LocalPA` 后游戏会使用内置广播。
- 本项目与所提及的品牌和交通机构无隶属或代言关系。项目代码尚未指定通用开源许可证，第三方内容遵循各自许可。
