<div align="center">

# 🏙️ City Action Prototype

**一款原创开放世界城市动作游戏原型 · Godot 4.7 · GDScript**

程序化生成的城市街区、第三人称角色、载具驾驶、交通与行人 AI、4 向红绿灯、通缉系统、昼夜循环——所有资源均为原创占位几何/贴图，**无任何版权素材**。

[English](#-english-summary) · [功能](#-功能) · [快速开始](#-快速开始) · [操作](#-操作) · [截图占位](#-截图占位) · [项目结构](#-项目结构)

</div>

---

## 📌 概览

| | |
|---|---|
| **引擎** | Godot 4.7 stable |
| **语言** | GDScript（strict 模式） |
| **渲染** | Forward+，PBR + SSAO + 轻 Bloom + ACES + 体积雾 |
| **目标硬件** | NVIDIA RTX 5060 / 8GB / 1080p @ 60 FPS |
| **代码量** | ~14 个脚本，约 2,900 行 |
| **资源** | 100% 程序化生成（贴图、几何、车漆、窗户），零外部资产 |
| **许可证** | MIT |

---

## ✨ 功能

### 🌍 城市与渲染
- 3×3 街区，9 栋楼、16 个十字路口、24 段道路
- **PBR 材质**：楼房 5 套配色，车漆金属感，路面沥青噪点
- **程序化窗户贴图**：256×256 暗/亮窗随机分布，每栋楼 UV 独立缩放
- **楼高 8–28m**，35% 概率屋顶带水箱/机房
- **街边道具**：长椅、垃圾桶、花坛、邮筒
- **街灯 + 可见灯泡**，夜间联动 Bloom 产生光晕
- **体积雾** 白天稀薄、夜间浓厚，街灯光柱感更明显
- **程序化天空**：太阳盘 + 顶/地平线颜色随时间插值

### 🚗 玩法
- **第三人称角色**：走/跑/跳、平滑轨道相机
- **载具驾驶**：油门/刹车/倒车/手刹，进出车无缝切换
- **交通 AI**：4 辆车沿路网行驶，遇障碍减速、路口红灯停车
- **4 向红绿灯**：16 个路口独立相位，5s 绿 + 1s 黄循环
- **行人 AI**：10 个 NPC 漫游，被通缉时四散奔逃
- **警车追逐**：0–3 星通缉，1 辆警车/星，红蓝灯交替闪烁
- **任务流**：走到绿标记 → 上车 → 开车到黄标记 → 投递事件 → 完成

### 🎮 UI / 系统
- **HUD**：任务文字、交互提示、通缉星号、时钟、瞬时提示
- **昼夜循环**：3 分钟一周期，太阳角度 + 环境光 + 雾密度同步
- **截图无关的调试**：headless 模式启动、每 5s 打印一次状态

---

## 🚀 快速开始

### 前置要求
- [Godot 4.7 stable](https://godotengine.org/download) （标准版，不需要 .NET / Mono）

### 启动
```bash
# 方式 1：双击 godot.exe → Open Project → 选本目录 → F5
# 方式 2：命令行
godot --path .
```

### 验证（无头）
无需显卡也可验证项目结构与启动逻辑：
```bash
godot_console.exe --headless --path .
```
成功输出大致如下：
```
[City] Built 9 blocks, 16 intersections, 24 road segments
[Main] City Action Prototype started
[Main] t=5.2 pos=(0,0,0) on-foot wanted=0 time=8.7h fps=...
```

---

## 🎮 操作

### 步行
| 键 | 动作 |
|---|---|
| `WASD` | 移动（以相机朝向为前） |
| `Shift` | 跑 |
| `Space` | 跳 |
| `E` | 上车（靠近车时） |
| 鼠标左键拖拽 / 方向键 | 旋转相机 |

### 驾驶
| 键 | 动作 |
|---|---|
| `W / S` | 油门 / 刹车·倒车 |
| `A / D` | 左右转向 |
| `Space` | 手刹 |
| `E` | 下车 |

### 调试
| 键 | 动作 |
|---|---|
| `R` | 重置玩家位置 |
| `T` | 时间快进 6 小时 |
| `B` | 通缉 +1 |
| `V` | 清空通缉 |

---

## 🖼️ 截图占位

> 本仓库暂未提供截图。视觉验证清单见 [`test.md`](test.md) — 27 项目视测试项按 P0/P1/P2 优先级排序。
>
> 推荐截图组合（交给多模态视觉模型做文字描述）：
> 1. 白天全景
> 2. 夜间街灯光柱
> 3. 驾驶中相机拉远
> 4. 加通缉后警车红蓝灯
> 5. 任务标记绿/黄光柱

---

## 📁 项目结构

```
CityAction/
├── project.godot               # 配置 + 输入映射 + autoload
├── scenes/
│   └── Main.tscn               # 根场景（空，靠代码构建世界）
├── scripts/
│   ├── Main.gd                 # 总入口：构建世界、装配系统
│   ├── World.gd                # autoload：跨系统状态 + 信号
│   ├── CityBuilder.gd          # 程序化城市 + 道路图 + 街边道具
│   ├── ProceduralTextures.gd   # 窗户/混凝土/沥青程序化贴图
│   ├── Player.gd               # 第三人称玩家 + 上下车交互
│   ├── ThirdPersonCamera.gd    # 轨道相机（步行/驾驶共用）
│   ├── Car.gd                  # 可驾驶 VehicleBody3D
│   ├── TrafficCar.gd           # 交通 AI（含红灯避让）
│   ├── TrafficLight.gd         # 4 向红绿灯状态机
│   ├── Pedestrian.gd           # 行人漫游 / 逃跑
│   ├── Police.gd               # 警车追逐 + 红蓝灯
│   ├── MissionManager.gd       # 任务状态机
│   ├── WantedSystem.gd         # 通缉级别 + 警车生成
│   ├── DayNight.gd             # 昼夜 + 天空 + 雾 + 街灯联动
│   └── HUD.gd                  # CanvasLayer 文字 UI
├── icon.svg                    # 项目图标
├── README.md                   # 本文件
├── DEVELOPMENT.md              # 开发日志（决策、踩坑、未完成项）
├── test.md                     # 27 项目视测试清单
├── LICENSE                     # MIT
└── .gitignore
```

---

## 🛠️ 技术栈

| 类别 | 选型 | 理由 |
|---|---|---|
| **引擎** | Godot 4.7 stable | 开源、轻量、原生 GDScript |
| **脚本** | GDScript（strict 模式） | 原生集成、迭代快、无需编译 |
| **物理** | VehicleBody3D + CharacterBody3D | 玩家/行人用 CB（稳定），车用 VB（真实悬挂） |
| **渲染** | Forward+ | 支持 SSAO / 体积雾 / 后处理 |
| **AI** | 状态机 + 简单路网查询 | 不用 NavigationServer，足够 prototype 体量 |
| **资产** | 全程序化 | 0 外部依赖、0 版权风险、可重复生成 |

---

## 📐 性能预算

| 资源 | 用量 |
|---|---|
| 贴图 | 8 张 256×256 RGBA8（共享） |
| 楼房 | 9 栋 ≈ 36 栋次 BoxMesh |
| 街边道具 | ~50 个 MeshInstance3D（无碰撞） |
| AI | 10 行人 + 4 交通车 + 最多 3 警车 + 16 路口红绿灯 |
| 后处理 | SSAO r=1.0、Bloom 弱、ACES tonemap |

预期 **1080p RTX 5060 稳定 60 FPS**。

---

## 🧪 测试与开发

- **手动目视测试清单**：[`test.md`](test.md)（27 项，按优先级排序）
- **无头烟雾测试**：`godot_console.exe --headless --path .`，启动日志 + 5s 状态行

---

## 📜 许可证

[MIT](LICENSE) — 2026 hy-8

---

## 🌐 English Summary

An original open-world city action game **prototype** built with **Godot 4.7** in GDScript. Everything is procedurally generated (no copyrighted assets, no external dependencies). The vertical slice includes a 3×3 city block with PBR materials and procedural window textures, third-person player, drivable vehicle with arcade physics, traffic AI with red-light stopping, pedestrian AI that flees on wanted, 4-way traffic lights at 16 intersections, a basic wanted/police system, day/night cycle with volumetric fog, and a HUD with mission/wanted/clock/prompts.

Built as a test of AI-assisted game development under headless constraints (no screenshot reading); the dev log including bug fixes, GDScript pitfalls, and the art-upgrade pass is kept out of this public repo.

**Quick start**: install Godot 4.7 stable, open this folder, press F5. Or run `godot_console.exe --headless --path .` to verify startup without a GPU.
