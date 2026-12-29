# 街道净空与郊区路面

## 复测方法

测试要指向含有已导入资源和原始 HK02 地图的完整 game 目录。Git 仓库只包含增量资源。以下命令在仓库根目录用 PowerShell 执行。把 $engine、$game、$scratch 分别指向 Godot 4.7.2 控制台、隔离游戏目录和空的工作目录。用独立的 APPDATA、LOCALAPPDATA、TEMP 和 TMP，不接触玩家存档。

```powershell
foreach ($test in 'test_pavement_grade','test_street_fixtures','test_street_passages','walk_audit','test_t2_streets') {
 & $engine --headless --path $game --script "$PWD/tools/$test.gd" -- --small --quality=2
 if ($LASTEXITCODE) { throw $test }
}
python tools/motor_audit.py --engine $engine --game $game --out "$scratch/current" --max-segments 0
```

用旧版游戏先跑一次 motor_audit.py，在新版复测中加 `--replay "$scratch/old"`，按相同的路线、分段、车型和进度放车，检查静态障碍。不可用的样本会单列。测试不覆盖动态避让、逆行、路边临时障碍或手动驾驶的所有轨迹。

## e658b95 后续复核

| 核查项 | 改前 | 改后 |
| --- | ---: | ---: |
| 既有 20 个分区同坐标高差超过 4 毫米的车道点 | 2,692 | 0 |
| 同样条件的步道点 | 676 | 0 |
| 全部 d*.hkm 分区，地表同层点 | 111,203 | 0 |
| 架空面同层点 | 18 | 0 |
| d1276 同坐标的不同层道路 | 8.58 米 | 8.58 米 |
| 全部分区地表类面心低于原始地形 | 22,298 | 0 |
| 全部分区地表类面心高过原始地形 22 厘米以上 | 7,200 | 0 |

共 1,102 个分区、1,796 个表面、12,087,240 个原始顶点。同层最大残差低于 0.95 毫米。离线统计按同材质、同 XZ 位置分组，抽样点是全量点的子集。高度检测限于三个原顶点比地形高 1.8 至 20 厘米的地表面。基线面心数扣除了旧运行时 17 个表面的补丁影响。额外的元朗 510 个三角形按实机九个坐标另测，均有铺面覆盖。专用机场路、高架桥和隧道不按地表阈值整平。

- 沙田清除 227755035 裙楼及独立店面引用，保留站上塔楼。在原道路两端补 42.62 米和 35.41 米两段，角色往返通行。元朗、屯门补回八段轻轨。端点扫描给出的 133 对车道和 46 对轨道只是方向、宽度相近的候选，除上列十段之外均未自动接通。列表也会命中尽端、站台、跨水及建筑两侧的道路。
- 199 个地块的 498 个已处理断面，Jolt、建筑轮廓、可见网格残留均为 0。上一版 74 个待查地块中核销 63 个。7 处邻楼共墙和入口涉及 17 个待核断面，另有机场替换区 4 处涉及 26 个断面，均未强行切穿。
- 21,484 条车辆路线和旧版 753 个车体接触样本，复核无静态楼体接触。步行复核覆盖 8 条线路、511 个锚点和 1,230 次扫掠。检测不覆盖任意驾驶轨迹或所有动态避让场景。
- 设施按实际车道及轨床宽度筛查。保留站点和灯号，空间紧张时改窄站牌，独立校验保留的设施。低地误标的水面只处理路轨附近、周围海岸掩码均为陆地的非沙地样本。

### 复现全量检查

```powershell
& $engine --headless --path $game --script "$PWD/tools/test_pavement_grade.gd" -- --small --quality=2 --all-pavement
& $engine --headless --path $game --script "$PWD/tools/test_tenant_routes.gd" -- --small --quality=2
python tools/audit_pavement_points.py $game --baseline "$previousGame/scripts/pavement_grade.hkd" --out "$scratch/replay"
python tools/survey_street_ends.py "$game/world" "$scratch/gaps"
```

$previousGame 为 e658b95 版本的 game 目录。新测试先走沙田补路，再循环走访新城市广场一期、形点 I、沙田中心、清涛商场的各个商场楼层，验证店卡、纪念章和升降机，最后检查国际金融中心二期非快捷楼层 67F。


## 离线数据

构建工具只在更换原始地图或修改规则后运行。用 Python 3.10 以上、NumPy 和 Shapely 2.1 以上。车流审计还需要 SciPy。

- `build_pavement_grade.py` 生成共边焊接与高差侧面。用 `--help` 查看参数。
- `build_street_kerbs.py --world "$game/world" --out "$scratch/kerbs"` 调用 street_links.py 生成 street_links.hkd，并生成 street_kerbs.hkd 和 junction_mask.hkd。
- `build_street_fixtures.py "$game/world" "$scratch/street_fixtures.hkd"` 生成路边设施位置、窄站牌、碰撞和批次修正。
- `build_street_ground.py "$game/world" "$scratch/street_ground.hkd"` 生成路轨周边陆地颜色修正。
- `build_street_passages.py --world "$game/world" --out "$scratch/passages"` 生成 street_passages.hkd、断面样本和中间文件。楼层、面序号和手工处理位置与原始地图绑定，输入变化后必须复核锚点，不得只替换测试期望。

核对后把 hkd 放入 game/scripts，保留 tools/street_mouths.csv 作为独立回归基准。运行时不依赖 Python、网络或工作目录。

## 元朗青岭苑和青岭公园

青岭苑是游戏原创小区。新增地点放在列表末尾，兼容旧存档的地点编号。街上按 Shift + F2 查看取景点，回车留在入口。也可在 M 地图选择第 24 项。楼门前按 F 循环选层、E 进入，屋里按 F 使用身边物品、Q 调节灯光、E 返回。每个可选楼层开放一套住宅，四座共有 26 个楼层、两种平面、四套配色。窗外使用街景相机。原车站的线路服务不因更换候车亭站名而改变。

- 复拍原坡路机位，在世界坐标 XZ (-14886, -16556) 地面以上 6 米看向 (-14845, -16556) 地面以上 2.1 米，垂直视场角 65 度。
- yul_clearance.gd 将原 17 个体量的外墙、屋顶、设备、入口和碰撞一起剔除。其面序号依赖原测绘数据，更新 b838、u838 或墙体包后需要复核。四座楼按各自西门街面标高与四角地形确定楼层基准。公园七条步道按地形折线切分，局部坡度大，不作无障碍路线承诺。
- test_tenant_routes.gd 从街道走到每座的西门，遍历全部可选楼层，检查起居室和阳台交互，再原路返回。从地图落点检查实际流送进来的公园并沿七条步道往返。
- 使用 NumPy、OpenCV 与 build_yul_shade.py --world <game/world> --out <scratch> 从原始光照数据生成 yul_838.hkd。复核后置于 game/scripts。用与上文相同的 headless 命令运行 tools/test_yul_shade.gd，核对 2,216 个受影响像素、完整光照区块、邻块及道路掩码。
