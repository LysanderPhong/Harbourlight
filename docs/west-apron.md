# 香港机场西机坪

从 T1 出口沿南侧服务路向 511–525 行驶，过 525 后跟随「西機坪」标牌，环路通向两排飞机。步行也可以到达。这里使用原有的备用停机位。西机坪的展示机保留原位，可飞版本从 T1 廊桥登机。场内摆放是游戏设计，并非香港机场实况。

## 廊桥登机和维港往返

在 T1 航班表按 Tab 切到「特殊機型」或直接点第五个标签。选中后按回车，用 F3 的本班机登机口前往廊桥。可以走过廊桥，也可以在闸口按 E 进舱。值机可选。在舱内按 E 入座出发。飞行中 E 切换客舱与外景，WASD 换座，V 切换人称，Q 返回。

| 班号 | 机型与涂装 | 廊桥 |
| --- | --- | --- |
| CA 9747 | 国航 747-400 | 29 |
| CI 9747、CI 9165 | 华航 747-400 梅花、旧版 B-165 | 66 |
| LH 9340、LH 9341 | 汉莎 A340-300 经典、星盟 | 29 |
| LX 9340、W5 9340 | 瑞航、马汉 A340-300 | 27 |
| EK 9380、NH 9380、EY 9380 | 阿联酋、ANA、阿提哈德 A380-800 | 62、64、66 |
| EY 9789 | 阿提哈德赛车 787-9 | 29 |

这些班号、时刻和机位为游戏编排。747 与 A380 主层入口前方有 16 级楼梯，进舱后可上下行。走到上层再按 E 会按所在位置选座。起飞后的活动沿用选座和自由环视。747 的短上层设公务舱，A380 上层设两舱。两层均用原有的宽体座椅、受压枕垫和侧窗镜头。布局为适配游戏人物与过道的近似。

## 源码试玩

恢复 0.9.9.1 的两个基础素材包后，运行 `python tools/restore_west_marks.py`。这一步从 Wikimedia Commons 取两份独立标志并核验 SHA-256。离线可用 `--source` 指向包含原名文件的目录。未安装时马汉、星盟机位保留原机。运行游戏不会访问网络。其余新模型随源码提供，重新生成可用 `python tools/build_west_aircraft.py`，需要 NumPy 和 SciPy，将替换三个机型的模型文件。

在独立测试资料夹下运行 `godot --path game --script <tools/check_airport.gd 的绝对路径> -- --walk-audit --quality=2`。完整检查需要两个标志。图形验证采用 Vulkan Forward+，1600×900，画质 2。以机头为原点，局部坐标 Y 朝上、Z 指向尾部，机位 (-77,6,-24) 对准 (0,7,28)，垂直视场角 32°。检查两侧时按飞机长度的一半对准机身中点，另从行人视角检查。

## 尺寸和参考资料

| 机型 | 长 × 展 × 高，米 | 参考 | 涂装 |
| --- | --- | --- | --- |
| 747-400 | 70.67 × 64.44 × 19.41 | [Boeing ACAP，第 31 页](https://www.boeing.com/content/dam/boeing/v2/airports/acaps/747-400_Rev_F.pdf) | [国航 B-2467](https://www.baaa-acro.com/spotting/b-2467)、[华航 B-165](https://www.baaa-acro.com/crash/crash-boeing-747-409-hong-kong)、[华航 B-18210](https://www.planespotters.net/photo/1341503/b-18210-china-airlines-boeing-747-409) |
| A340-300 | 63.66 × 60.30 × 16.91 | [Airbus，第 39–40 页](https://www.aircraft.airbus.com/sites/default/files/2025-12/AC_A340-200-300_20251201.pdf) | 汉莎经典、星盟、马汉、[瑞航大字标](https://jbjets.ch/blog/swiss-a340/)配原创山形腰线 |
| A380-800 | 72.73 × 79.75 × 24.09 | [Airbus，第 34–35 页](https://www.aircraft.airbus.com/sites/default/files/2025-12/AC_A380_20251201.pdf) | [阿联酋新涂装](https://www.emirates.com/media-centre/emirates-unveils-new-signature-livery-for-its-fleet/)、[ANA 蓝色海龟](https://thepointsguy.com/news/ana-gets-its-first-a380/)、阿提哈德 |
| 787-9 | 沿用原有机型 | 原机坪模型 | 阿提哈德赛车配色，ANA 保留常规版 |

三视图侧面、俯视、正面投影与图纸掩膜的交并比依次为 747 的 0.921 / 0.945 / 0.726、A340 的 0.896 / 0.903 / 0.732、A380 的 0.907 / 0.922 / 0.736。图纸含标注和剖面线，正面细件误差较大。数值只用于轮廓检查。题字、彩绘、尾部弧线和位置均为照片估算，旧华航题字使用[霞鹜文楷](https://github.com/lxgw/LxgwWenKai)生成字形。特殊涂装为游戏近似，未使用实拍照片作纹理。

[马汉标志](https://commons.wikimedia.org/wiki/File:Mahan_Air_Logo.png) 和 [星盟标志](https://commons.wikimedia.org/wiki/File:Star_Alliance_Logo.svg) 分别按原文件及 GDilemma 重绘版本核对。商标归各自权利人，项目与相关公司无隶属或赞助关系。
