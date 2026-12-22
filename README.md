# 暮港 / Harbourlight

《暮港》是一款以香港为舞台的单人离线城市漫游游戏。你可以沿着电车轨道走过港岛街市，坐上双层电车，到上层看招牌和街角从窗边掠过。想换个角度看香港，也可以去赤鱲角机场，挑一个靠窗座位，从空中认出刚刚走过的海滨。

**[下载 Windows x64 试玩版 · 0.9.9.2](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.2/Harbourlight-0.9.9.2-Windows-x64.7z)**　·　[下载页面](https://github.com/LysanderPhong/Harbourlight/releases/tag/v0.9.9.2)　·　[SHA-256 校验值](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.2/SHA256SUMS.txt)

![黄昏的维多利亚港，隔海望向中环天际线](docs/victoria-harbour-dusk.png)

## 下载与启动

试玩包对应下载链接中标明的发行版本。`main` 分支合并的开发改动会随之后的试玩包发布。

Windows 64 位玩家只需下载上方的 **.7z 试玩包**。无需登录 GitHub，也无需安装 Godot 或 Python。

1. 预留约 6 GB 空间，用 [7-Zip](https://www.7-zip.org/) 将整个压缩包解压到新文件夹。
2. 双击解压后的 `Harbourlight.exe`，在标题画面按回车。请将 `Harbourlight.pck`、`Licenses` 和 `LocalPA` 留在程序旁边。
3. 按 **F1** 查看操作，**Esc** 暂停或调整画质，**F11** 切换全屏。首次进入大型室内场景时，加载和编译材质可能需要一点时间。

按 **F5** 保存进度，**F9** 读取。存档和设置保存在 `%APPDATA%\Harbourlight090Citywalk`，与游戏文件夹分开。

## 第一次走上街头

先按 **M** 打开城市地图，找找中环海滨。沿海边走到摩天轮附近，转身望向维港，试试用第一人称看夕阳。想回到中环时，按 **Home**。

| 在街上 | 键盘和鼠标 |
| --- | --- |
| 走路与环顾 | **WASD** 移动，鼠标转动视角，**V** 切换视角，滚轮调整距离 |
| 跑步与跳跃 | 按住 **Shift** 跑步，**Tab** 切换常跑，空格跳跃 |
| 进入建筑 | 从正门走入，或靠近入口按 **E** 互动。进入室内后按 **Q** 体验当地活动 |
| 驾车 | 靠近车辆按 **F** 上下车，**WASD** 驾驶，空格拉手刹，**C** 回望，**B** 鸣笛 |
| 遇到卡位 | **R** 脱困，**Home** 返回中环 |

| [![香港街头的双层电车](docs/hong-kong-tram.png)](docs/hong-kong-tram.png) | [![中环海滨摩天轮与夕阳](docs/central-wheel.png)](docs/central-wheel.png) |
|:---:|:---:|
| 香港街景 · 双层电车 | 中环海滨 · 黄昏 |

## 搭电车和港铁

**叮叮车**　按 **U** 打开线路图，点击车站，按 **Tab** 切换起点和终点。第一次可以选石塘咀到跑马地，按回车前往车站，搭 T4 到西港城，再换乘 T2。乘车时按 **V** 切换上下层。

**港铁**　按 **I** 查看线路图。走进车站，按 **E** 乘车，在车上按 **V** 换座。想离开站台时按 **Q**。喜欢逛街的话，可以在元朗下车，沿街看看店铺和骑楼。

## 拍一张黄昏的香港

按 **F2** 浏览取景点，或在街上按 **P** 进入摄影模式。用 **WASD** 移动镜头，**E / Q** 升降，滚轮变焦。按 **Y** 切换天气，**K** 调整夕阳光雾。构图后按 **H** 隐藏界面，**F12** 拍照。按 **P** 退出摄影，再按 **O** 打开城市影集。

## 从赤鱲角机场起飞

![香港国际机场一号客运大楼，值机柜台与离港航班显示屏](docs/terminal-one.png)

### 选航班与登机

在机场离港大堂按 **F** 打开航班表。航空公司下方是本班执飞机型，彩绘航班还会标出涂装名称。用 **Tab** 切换分类，也可直接点击表头下方的标签。

- **彩繪機** 收录 32 班主题涂装航班，包括星宇空山基、全日空蓝海龟、汉莎星空联盟和阿提哈德 McLaren。
- **特殊機型** 收录 11 班廊桥航班，涵盖 747-400、A340-300、A380-800 和 787-9。想走楼梯上二层，可以选华航 **CI 9165** 或全日空 **NH 9380**。

按 **Enter** 确认，在 **F3** 中选本班登机口。想体验值机可以先去柜台，也可以直接登机。班表和机型均为游戏设定。

![离港航班表，按彩绘机筛选并查看执飞机型](docs/airport-liveries.png)

| 想体验的路线 | 怎么走 |
| --- | --- |
| 近机位登机 | 选 **国泰航空 CX 105**，沿廊桥走进 A350-900，或在入口按 **E** 快速进舱。 |
| T2 步行登机 | 选 **UO 522**。在 T2 的 U 区按 **E** 值机，回中央通道过安检，右转沿商店街走到 **301** 号口。UO 598、716、822 分别在 302、303、304 号口。客运廊按游戏里的建成设想布置。 |
| 接驳巴士 | 选 **5J 115**，到 521 号候车点按 **E** 上车。到站后按 **E** 下车，沿登机梯走到平台，再按 **E** 进舱。 |
| 宽体客舱 | 选 **中华航空（华航）CI 904**，登上 A350-900，走进双通道客舱，试试不同排的窗景。 |

### 选座与飞行视角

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

| [![国泰航空 CX 105 飞越香港岛](docs/cathay-cx105.png)](docs/cathay-cx105.png) | [![中华航空 CI 904 飞越维港](docs/china-airlines-ci904.png)](docs/china-airlines-ci904.png) |
|:---:|:---:|
| 国泰航空 · CX 105 | 中华航空（华航）· CI 904 |

<details>
<summary>开发与贡献 · 从源码运行游戏</summary>

日常开发从最新的 `main` 创建分支，验证后提交 PR。要复现本次发行，请检出 [v0.9.9.2](https://github.com/LysanderPhong/Harbourlight/tree/v0.9.9.2)。开发环境使用 **Godot 4.7.2** 和 **Python 3.10+**。

### 运行完整游戏

仓库包含脚本、场景、着色器和部分基础资源。另下载 [Assets.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-Assets.zip) 和 [World.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-World.zip)，保留原文件名，将两个压缩包放在同一目录。

在仓库根目录运行以下命令。将 `Downloads` 换成压缩包所在目录，确保 `godot` 指向对应版本的可执行文件。

~~~sh
python tools/restore_assets.py Downloads
python tools/restore_west_marks.py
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

</details>

## 数据与许可

- 地图数据 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)，原始摘录来自 [Geofabrik](https://download.geofabrik.de/asia/china/hong-kong.html)。公开地理数据按 [ODbL 1.0](licenses/ODbL-1.0.txt) 提供。[MapData.zip](https://github.com/LysanderPhong/Harbourlight/releases/download/v0.9.9.1/Harbourlight-0.9.9.1-MapData.zip) 含地图摘录和提取工具，运行游戏无需下载。
- 电车线路参考香港电车的[东行](https://hktramways.com/images/googleMap/HK-tram-route-map-EB.pdf)与[西行](https://hktramways.com/images/googleMap/HK-tram-route-map-WB.pdf)路线图。游戏中的地理、班次和航线经过调整，请勿用于现实出行。
- 字体由 [Noto Sans CJK](licenses/NotoSansCJK-OFL.txt) 与 [Noto Serif CJK](licenses/NotoSerifCJK-OFL.txt) 裁剪、改名，© Adobe，采用 [SIL OFL 1.1](licenses/OFL.txt)。另见 [Godot 许可](licenses/Godot-Licenses.txt)和[第三方资料](licenses)。
- [外置广播片段来源](licenses/Broadcast-Sources.txt)已列明，公开再分发授权尚未核实。移走 `LocalPA` 后游戏会使用内置广播。
- 本项目与所提及的品牌和交通机构无隶属或代言关系。项目代码尚未指定通用开源许可证，第三方内容遵循各自许可。
