# 街道净空与郊区路面

## 复测方法

测试要指向含有已导入资源和原始 HK02 地图的完整 game 目录。Git 仓库只包含增量资源。以下命令在仓库根目录用 PowerShell 执行。把 $engine、$game、$scratch 分别指向 Godot 4.7.2 控制台、隔离游戏目录和空的工作目录。用独立的 APPDATA、LOCALAPPDATA、TEMP 和 TMP，不接触玩家存档。

```powershell
foreach ($test in 'test_pavement_grade','test_street_passages','walk_audit','test_t2_streets') {
 & $engine --headless --path $game --script "$PWD/tools/$test.gd" -- --small --quality=2
 if ($LASTEXITCODE) { throw $test }
}
python tools/motor_audit.py --engine $engine --game $game --out "$scratch/current" --max-segments 0
```

用旧版游戏先跑一次 motor_audit.py，在新版复测中加 `--replay "$scratch/old"`，按相同的路线、分段、车型和进度放车，检查静态障碍。不可用的样本会单列。测试不覆盖动态避让、逆行、路边临时障碍或手动驾驶的所有轨迹。

## 本轮核对

| 范围 | 对照版 90ccbf1 | 处理后 |
| --- | ---: | ---: |
| 9 个中心点各向外 200 米，同材质共边高差超过 4 毫米 | 3,295 | 0 |
| 荔枝角抽样范围内三角形中心低于地面的车道 / 步道 | 15 / 13 | 0 / 0 |
| 134 处楼体的 336 个断面，渲染网格和墙体实测 | 336 处受阻 | 0 处受阻 |
| 可生成车辆的中心线和楼体平面相交段 | 28 | 0 |
| 旧版 Jolt 车体接触样本 | 753 | 0，全部可回放 |
| 飞机场 T2 旧路线穿过新机坪 | 22 | 0 |

九处抽样为乐富、沙田、元朗、东涌、荔枝角、粉岭、钻石山、将军澳及乌溪沙。只有一个共同顶点的路面不属于共边项。较大范围的点位统计仍有 3,368 个差值超过 4 毫米，包含独立边沿与分层道路，需按位置复核。另有 60 个楼体网格匹配不唯一，10 个层高或轮廓复杂，4 个处在机场替换区，未自动切开。不能从样本推断每一条支路都能开车通过。

乐富广场移除的是上部跨街体量 184284415，与下层商场 158466417 分开。其余楼体的通行口以真实路面、墙面和层高共同决定，保留上部建筑，碰撞、行走判定及遮挡代理同步修改。支路口和校准过的过街线使用低路缘。导向图只在启动时复查已知冲突区，玩家和行人共用结果。T2 裁掉旧机坪内的生成点后，估计可达车流路径由 21,493 变为 21,484，另保留了 13 条斜向主路。

## 离线数据

三个构建工具只在更换原始地图或修改规则后运行。用 Python 3.10 以上、NumPy 和 Shapely 2.1 以上。车流审计还需要 SciPy。

- `build_pavement_grade.py` 生成共边焊接与高差侧面。用 `--help` 查看参数。
- `build_street_kerbs.py --world "$game/world" --out "$scratch/kerbs"` 生成街区分块的 street_kerbs.hkd 和 junction_mask.hkd。
- `build_street_passages.py --world "$game/world" --out "$scratch/passages"` 生成 street_passages.hkd、断面样本和中间文件。楼层、面序号和手工处理位置与原始地图绑定，输入变化后必须复核锚点，不得只替换测试期望。

核对后把 hkd 放入 game/scripts，保留 tools/street_mouths.csv 作为独立回归基准。运行时不依赖 Python、网络或工作目录。
