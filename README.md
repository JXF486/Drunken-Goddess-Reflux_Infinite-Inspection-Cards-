# 酒鬼女神的酒诡 — 酒杯度数透视 (Glass Reader)

[![Platform](https://img.shields.io/badge/Windows-10%20%2F%2011-0078D6?logo=windows&logoColor=white)](#环境要求)
[![Python](https://img.shields.io/badge/Python-3.8%2B-3776AB?logo=python&logoColor=white)](#环境要求)
[![UE4SS](https://img.shields.io/badge/UE4SS-Lua%20Mod-8A2BE2)](https://github.com/UE4SS-RE/RE-UE4SS)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

Steam 游戏《[酒鬼女神的酒诡 / PUKEY GODDESS SHOT TRICK](https://store.steampowered.com/app/4150720/)》"三杯盲选"环节的实时读数工具。

三只酒杯各带一个度数，洗牌换位后要你盲选一杯喝下。本工具在屏幕顶部悬浮窗实时显示 **左 / 中 / 右** 三杯的真实度数；杯子换位时数值自动跟随刷新，选杯前就能看清每一杯。

> 本工具仅供单机娱乐与 UE4 逆向技术学习。它只读取游戏内存，不修改游戏数据、存档或游戏文件。

## 效果

![悬浮窗效果](docs/overlay.jpg)

*换位动画结束后，悬浮窗显示的 左/中/右 与杯中实际度数一致。*

![换位跟踪](docs/swap-tracking.jpg)

*杯子上方还是问号时，悬浮窗已经按杯子的实时位置给出排列，不必等数字揭晓。*

## 功能特性

- **实时读数**：每 0.3 秒读取三只杯子的真实度数，按世界坐标 X 自动排序为 左/中/右
- **换位自动跟随**：排序依据是杯子的实时坐标而非固定槽位，洗牌后无需任何操作
- **防抖刷新**：坐标连续两次一致才更新，换位动画中不会闪出错误排列
- **随开随关**：Esc 或点 `×` 关闭；桌面快捷方式再点一次即可开关
- **自动显隐**：只在酒杯环节显示数据，离开环节回到"等待数据"状态
- **一键安装/卸载**：自动定位 Steam 库与游戏目录，卸载后游戏恢复原状

## 环境要求

| 项目 | 要求 |
|---|---|
| 系统 | Windows 10 / 11（64 位） |
| 游戏 | Steam 版《酒鬼女神的酒诡》，且至少启动过一次 |
| Python | Python 3.8+（tkinter 为标准库，无需额外 pip 包） |
| 权限 | 通常无需管理员；若 Steam 库在受保护目录，安装时可能需要 |

## 快速开始

1. **安装游戏**：在 Steam 安装并至少启动一次《酒鬼女神的酒诡》。
2. **安装 Python 3**：从 [python.org](https://www.python.org/downloads/) 下载，安装时勾选 **Add python.exe to PATH**。
3. **获取本仓库**：点击 GitHub 的 `Code → Download ZIP` 解压，或执行
   ```bash
   git clone https://github.com/JXF486/Drunken-Goddess-Reflux_Infinite-Inspection-Cards-.git
   ```
4. **运行安装脚本**：右键 `install.ps1` → **使用 PowerShell 运行**。
   若被系统策略拦截，以管理员打开 PowerShell 后执行：
   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\install.ps1
   ```
5. 看到 `=== 安装完成! ===` 即可。

安装脚本会自动完成：定位 Steam/游戏目录 → 复制 UE4SS 运行时与读数 mod → 部署悬浮窗 → 创建桌面快捷方式「酒杯读数悬浮窗」。

> 只想确认游戏路径是否被识别？运行 `powershell -ExecutionPolicy Bypass -File .\install.ps1 -DetectOnly`。
> Steam 不在默认位置时，可加 `-SteamPath "D:\Steam"`。

## 使用

1. 正常启动游戏（建议 **无边框窗口 / 窗口模式**，独占全屏可能遮住悬浮窗）。
2. 双击桌面快捷方式 **「酒杯读数悬浮窗」**，或运行游戏目录下的 `start_overlay.bat`。
3. 进入酒杯环节，悬浮窗自动显示 左/中/右 度数；换位后等数字稳定再选杯。
4. **关闭**：点悬浮窗右上角 `×` 或按 `Esc`（先点一下悬浮窗让它获得焦点）。
5. **再次开关**：再双击一次桌面快捷方式即可在 开/关 之间切换。
6. 拖动悬浮窗空白处可调整位置。

> 读数 mod 随游戏加载，只写一个状态文本文件，不参与游戏逻辑。关闭悬浮窗即等同于关闭整个工具。

## 工作原理

游戏使用 UE5 (Shipping) 制作。本工具通过 [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS)（`dwmapi.dll` 代理注入）加载 Lua mod：

1. Hook `BCS_Glass:ApplyWideNumber`，在游戏给杯子赋值时捕获"杯子对象 → 度数"。
2. 每 0.3 秒读取 `BCS_MainGameSubsystem.GlassPlacementHandler.GlassesOnBoard`：
   - `DrinkData.Alcohol / FinalAlcohol`：该杯真实度数；
   - `K2_GetActorLocation().X`：该杯当前世界坐标（决定屏幕左右）。
3. **按实时坐标 X 排序**后写入 `CupState.txt`。洗牌时杯子对象飞到新位置，坐标随之变化，排序结果自动跟随，因此显示的永远是当前真实排列。
4. Python 悬浮窗读取状态文件渲染，带防抖与过期灰显。

关键点在于"按对象实时坐标排序"，而不是按固定数组槽位或回合记录——这也是本项目最核心的适配思路。

## 项目结构

```
├── install.ps1                # 一键安装（自动定位 Steam 游戏目录）
├── uninstall.ps1              # 一键卸载（恢复游戏原状）
├── overlay.py                 # 悬浮窗（Python tkinter）
├── start_overlay.bat          # 启动悬浮窗
├── toggle_overlay.bat         # 开关切换（桌面快捷方式指向它）
├── CupReaderMod/
│   └── Scripts/main.lua       # UE4SS 读数 mod 源码
├── ue4ss-runtime/             # 随附的 UE4SS 运行时（含注入代理 dwmapi.dll）
└── docs/                      # 截图
```

## 故障排查

| 现象 | 处理 |
|---|---|
| 悬浮窗一直显示"等待数据" | 确认已进入酒杯环节；确认游戏目录 `Binaries\Win64` 下会生成 `CupState.txt` |
| 提示找不到 Python | 重新安装 Python 3 并勾选 Add to PATH，然后重跑 `install.ps1`；不要使用 Microsoft Store 的 python 占位程序 |
| `install.ps1` 被策略拦截 | 管理员 PowerShell 执行 `Set-ExecutionPolicy -Scope Process Bypass` 后重试 |
| 数字换位后不刷新 | 等换位动画结束（约 1–3 秒）；仍不变则关闭悬浮窗重开 |
| 悬浮窗被游戏画面遮住 | 游戏改为"无边框窗口"模式；独占全屏会覆盖所有置顶窗口 |
| 关闭按钮没反应 | 先点一下悬浮窗使其获得焦点，再按 `Esc`；或直接点 `×` |
| 杀毒软件提示 `dwmapi.dll` | 该文件是开源 UE4SS 注入器，添加信任/排除即可 |
| 游戏更新后失效 | 游戏类名或结构可能变化，需要重新适配 mod |
| 想确认卸载会删哪些文件 | `powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -DetectOnly` |

## 卸载

运行仓库中的 `uninstall.ps1`（右键 → 使用 PowerShell 运行）。脚本会关闭悬浮窗，并删除注入的 `dwmapi.dll`、`ue4ss` 文件夹、悬浮窗脚本、状态/日志文件以及桌面快捷方式，游戏恢复原状。

## 已验证场景

- 多轮端到端实测：按悬浮窗预测选杯 → 记分板核对，连续通过
- 负数度数、三杯同值、洗牌换位、快速连续换位
- 悬浮窗先开 / 后开、游戏先启动 / 后启动
- 安装 → 卸载 → 再安装的完整流程

## English

A real-time "glass reader" overlay for the three-cup blind-pick minigame in *PUKEY GODDESS SHOT TRICK* (Steam). A Lua mod loaded through UE4SS reads each glass's true alcohol value and sorts the three glasses by their live world-X position, so the overlay always shows the actual left/center/right arrangement even after the shuffle. A small Python/tkinter overlay reads the state file and stays on top of the game. Windows only; no game files or saves are modified. Install with `install.ps1`, uninstall with `uninstall.ps1`.

## 致谢

- [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) — Unreal Engine scripting system / injector
- 游戏《酒鬼女神的酒诡》由 Alliance Arts 开发

## License

[MIT](LICENSE)
