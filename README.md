# 酒鬼女神的酒诡 — 酒杯度数透视 (Glass Reader)

Steam 游戏《[酒鬼女神的酒诡 / PUKEY GODDESS SHOT TRICK](https://store.steampowered.com/app/4150720/)》的"三杯盲选"环节实时读数工具。

游戏里三个酒杯各自带有度数，会随机交换位置后让你盲选一杯喝下。本工具在悬浮窗实时显示 **左 / 中 / 右** 三只杯子的真实度数，换位后自动刷新，帮你在选杯前看清每一杯。

> ⚠️ 本工具仅供单机娱乐与学习 UE4 逆向技术使用，只读取游戏内存，不写入、不修改任何游戏数据与文件。

---

## 效果

游戏顶部悬浮一个小窗口：

```
🍷 酒杯度数（左 · 中 · 右）
     左      中      右
     1       5       1
数据更新于 17:20:40（随换位自动刷新）
```

- 杯子换位动画结束后数值**自动刷新**为最终排列
- 进入/退出酒杯环节自动显隐，无需任何操作

## 安装（一键）

**前置条件**
1. Steam 版《酒鬼女神的酒诡》已安装
2. Python 3（[python.org](https://www.python.org/downloads/) 下载，安装时勾选 **Add to PATH**）——悬浮窗需要

**步骤**
1. 下载/克隆本仓库
2. 右键 `install.ps1` → **使用 PowerShell 运行**（若被策略拦截：以管理员打开 PowerShell，执行
   `Set-ExecutionPolicy -Scope Process Bypass` 后再运行）
3. 看到"安装完成"即可

安装脚本会自动：定位 Steam 库中的游戏目录 → 复制 UE4SS 运行时与读数 mod → 安装悬浮窗脚本。

## 使用（随开随关）

1. 正常启动游戏
2. 双击游戏目录（`...\Binaries\Win64\`）下的 **`start_overlay.bat`** 打开悬浮窗
3. 进入酒杯环节，悬浮窗自动显示 左/中/右 度数；**换位后数值自动更新**，等数字稳定再选杯
4. **关闭**：悬浮窗上按 `Esc` 或点右上角 `×`；**重开**：再次双击 `start_overlay.bat`
5. 不想用了：运行 `uninstall.ps1` 一键还原游戏原状

> 读数 mod 随游戏常驻，只写一个状态文本文件，不参与游戏逻辑；关闭悬浮窗即完全"关闭"工具。

## 工作原理

游戏为 UE5 (Shipping) 制作。通过 [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS)（`dwmapi.dll` 代理注入）加载 Lua mod：

1. Hook `BCS_Glass:ApplyWideNumber` —— 游戏给每只杯子设置数字时捕获（杯子对象 → 度数）
2. 每 0.3s 读取 `BCS_MainGameSubsystem.GlassPlacementHandler.GlassesOnBoard`：
   - 每个玻璃杯对象的 `DrinkData.Alcohol / FinalAlcohol` = 该杯真实度数
   - 每个玻璃杯对象的 `K2_GetActorLocation().X` = 该杯实时屏幕左右位置
3. **按实时世界坐标 X 排序** 后写入 `CupState.txt` —— 洗牌换位时杯子对象飞到新位置，坐标随之变化，排序结果自动跟随，因此显示的永远是当前真实排列
4. 悬浮窗（Python tkinter）读取状态文件渲染显示，带防抖（坐标落定才更新）与过期提示

## 故障排查

| 现象 | 处理 |
|---|---|
| 悬浮窗一直"等待数据" | 确认已进入酒杯环节（瓶子上显示数字的画面之后）；确认游戏目录下生成了 `CupState.txt` |
| 悬浮窗数字不变 | 等换位动画结束（约几秒）会自动刷新；仍不变则关闭悬浮窗重开 |
| install.ps1 被拦截 | 管理员 PowerShell 执行 `Set-ExecutionPolicy -Scope Process Bypass` |
| 杀毒软件提示 dwmapi.dll | UE4SS 为开源注入器，添加信任即可 |
| 游戏更新后失效 | 类名/结构可能变化，需要重新适配 |

## 文件结构

```
├── install.ps1            # 一键安装
├── uninstall.ps1          # 一键卸载
├── overlay.py             # 悬浮窗（Python tkinter）
├── start_overlay.bat      # 悬浮窗启动器（游戏目录内运行）
├── CupReaderMod/
│   └── Scripts/main.lua   # UE4SS 读数 mod 源码
├── ue4ss-runtime/         # UE4SS v4.0.0 运行时（含注入代理 dwmapi.dll）
│   ├── dwmapi.dll
│   └── ue4ss/…
└── docs/                  # 截图与说明
```

## 免责声明

本项目与游戏开发商 Alliance Arts 无关，仅供学习交流。请在单机环境下合理使用，勿用于直播破坏他人观感（或提前和观众说明）。

## License

MIT
