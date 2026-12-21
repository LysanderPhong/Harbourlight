# 暮港 / Harbourlight

在香港街区步行、驾车、坐电车和港铁，也可以在机场挑选航班，乘接驳巴士去停机坪，再坐飞机看维港。Windows x64 单人离线试玩。

**[下载 0.9.9.1 游戏本体 · Windows x64 · 1.99 GiB](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-Windows-x64.7z)**　[发布说明与校验值](https://github.com/LysanderPhong/Harbourlight/releases/tag/v0.9.9.1)

玩家只需上面的一个文件。用 [7-Zip](https://www.7-zip.org/) 完整解压到新文件夹，保留同目录的资源，双击 Harbourlight.exe，在标题页按回车。无需安装 Godot 或 Python。按 F1 查看操作，按 Esc 暂停或调整画质。

## 从机场出发

在机场选择 UO 616 或 KE 2012，按 F3 前往登机口。到入口按 E 进舱，再按 E 起飞，值机可选。也可试 5J 115，从 521 号候车点乘巴士到远机位。

| 飞行操作 | 按键 |
|---|---|
| 客舱与机外切换 | E |
| 前后左右换座 | WASD 或方向键 |
| 环视、调节视角 | 鼠标、滚轮 |
| 客舱第一与第三人称 | V 或 C |
| 回正、隐藏界面 | R、H |
| 倍速、跳阶段、返回机场 | T、空格、Q |

## 还原完整工程

1. 检出 v0.9.9.1 或以它为基础的开发分支。Godot 版本为 4.7.2。
2. 从同一发布页下载 [Assets.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-Assets.zip) 和 [World.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-World.zip)，保留完整文件名，放在同一个下载目录。
3. 在仓库根目录运行下列命令。将 Downloads 换成实际下载目录，使用 Python 3.10 或更高版本。还原脚本校验 SHA-256，保留已有文件。切换较旧的数据版本时建议使用新工作目录。

~~~sh
python tools/restore_assets.py Downloads
godot --headless --path game --import
godot --path game
~~~

地图来源摘录与提取工具见 [MapData.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-MapData.zip)。这些文件供查阅，游戏直接读取 World 中的地图。独立的 LocalPA 录音位于 Windows 游戏包中，开发版默认使用包内的三语广播。

代码修改请从最新开发基线开分支，经过测试后提交 PR。不要提交本地缓存、存档、导出包或登录信息。大型资源变更请另附版本、来源和校验值。详见 [贡献指南](CONTRIBUTING.md)。

## 开发者预览 · 港岛电车换乘

只想试电车规划器时，可以省略两个资源包。

安装 Godot 或 Python。

## 开发者预览 · 港岛电车换乘

这个仓库包含 0.5.5 的游戏脚本、场景入口、着色器和一个可运行的港岛电车规划器。完整三维城市依赖另行管理的模型、音频、地图分块和烘焙数据。只克隆本仓库能运行电车规划器，无法导出完整游戏。

安装 Godot 4.7.2 和 Python 3.10 或更新版本。以下命令在仓库根目录执行，Godot 不在 PATH 时用 `--godot` 指向可执行文件。无需安装第三方 Python 包。

```sh
python tools/preview.py
python tools/preview.py --test
```

启动时显示石塘咀往跑马地的路线，在西港城从 T4 换到 T2。点地图或右侧列表选站，Tab 切换起终点，X 对调，方向键筛选线路和车站，Enter 放大行程，Esc 退出。蓝点标记起点。游戏内在街面按 U 打开线路图，Enter 会带你前往车站。

![电车规划器的换乘示例](docs/tram.png)

预览直接读取 `game/scripts` 中的电车代码。运行时会在 `.build/tram` 生成小工程，可以用 Godot 打开。请在源文件上修改，生成目录会由脚本刷新。

## 历史版本 0.5.5

- 站体与地形修正包括清除地面上误建的地下结构，疏通部分站口，补充外围林地、街道绿化和乐园步道。
- 机场调整了车站顶板和航站楼可见范围，补齐天际走廊另一端的楼梯、候机区以及 12 个登机口的 A、B 廊桥。卫星厅供步行参观，未开放登机和飞机客舱。
- 视角和时间调整包括门厅玻璃的离轴投影、酒店窗景、日间阴影和夜间窗灯。
- 交通调整包括路边停车数量、车流、线路地图、同名站换乘以及上下车转换。

部分改动依赖本地地图数据。地理和交通信息按游戏节奏做了取舍，现实出行请查运营方资料。

## 项目结构

| 目录 | 用途 |
| --- | --- |
| `game/scripts` | 游戏主循环、交通、建筑、室内和 UI |
| `game/shaders` | 城市表面、玻璃、水面、天空、灯光等 |
| `game/world/ding_routes.hkd` | 双向运行轨迹和车站序列 |
| `game/art/plan.png` | 游戏地图底图 |
| `preview` | 独立预览的窗口和输入适配 |
| `tools` | 准备预览与运行测试 |

## 数据和许可

地图数据 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) ，原始区域摘录来自 [Geofabrik](https://download.geofabrik.de/asia/china/hong-kong.html)。公开的地理数据按 [ODbL 1.0](licenses/ODbL-1.0.txt) 提供。游戏内坐标以米为单位，轨迹和停站序列经过编辑。`ding_routes.hkd` 的前四字节为解压后长度的小端无符号整数，后接 zlib 压缩的 UTF-8 JSON，包含各运行方向的 points 和 stops。每个站点含中文名、英文名、标识和沿线里程。线路参考[香港电车东行](https://hktramways.com/images/googleMap/HK-tram-route-map-EB.pdf)及[西行](https://hktramways.com/images/googleMap/HK-tram-route-map-WB.pdf)路线图。

字体由 Noto Sans CJK 和 Noto Serif CJK 裁剪、改名，© Adobe，采用 [SIL OFL 1.1](licenses/OFL.txt)。见 [Sans](licenses/NotoSansCJK-OFL.txt) 和 [Serif](licenses/NotoSerifCJK-OFL.txt) 文件。[Godot 许可说明](licenses/Godot-Licenses.txt)随附。项目与所提及的交通机构及品牌无隶属或代言关系。

项目代码暂未指定通用开源许可证，各项第三方内容遵守各自许可。提交修改请阅读 [贡献指引](CONTRIBUTING.md)。
