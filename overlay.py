# -*- coding: utf-8 -*-
"""酒杯读数悬浮窗 — 读取 UE4SS CupReader mod 写入的 CupState.txt，实时显示 左/中/右 数字。

随开随关：双击 start_overlay.bat 打开；Esc 或右上角 × 关闭。
"""
import os
import re
import sys
import tkinter as tk

APP_W, APP_H = 500, 120
REFRESH_MS = 250
STALE_AFTER_S = 6  # 状态文件超过该秒数未更新则视为过期(灰显)


def find_game_dir():
    """通过 Steam 注册表 + libraryfolders.vdf 自动定位游戏 Win64 目录。"""
    import winreg
    steam = None
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam") as k:
            steam = winreg.QueryValueEx(k, "SteamPath")[0]
    except OSError:
        steam = r"C:\Program Files (x86)\Steam"
    libs = [steam]
    vdf = os.path.join(steam, "steamapps", "libraryfolders.vdf")
    try:
        with open(vdf, "r", encoding="utf-8", errors="replace") as f:
            libs += re.findall(r'"path"\s+"([^"]+)"', f.read())
    except OSError:
        pass
    for lib in libs:
        p = os.path.join(lib, "steamapps", "common", "PUKEY_GODDESS_SHOT_TRICK",
                         "PUKEY_GODDESS_SHOT_TRICK", "Binaries", "Win64")
        if os.path.isdir(p):
            return p
    return None


GAME_DIR = find_game_dir()
CANDIDATES = []
if os.path.isfile(os.path.join(os.path.dirname(os.path.abspath(__file__)), "CupState.txt")):
    CANDIDATES.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "CupState.txt"))
if GAME_DIR:
    CANDIDATES.append(os.path.join(GAME_DIR, "CupState.txt"))
STATE = CANDIDATES[0] if CANDIDATES else "CupState.txt"

root = tk.Tk()
root.overrideredirect(True)
root.attributes("-topmost", True)
root.attributes("-alpha", 0.94)
bg, fg_dim, fg_accent = "#160409", "#8a7078", "#ff2e78"
root.configure(bg=bg)

W, H = 520, 128
sw = root.winfo_screenwidth()
root.geometry(f"{W}x{H}+{sw // 2 - W // 2}+36")

frame = tk.Frame(root, bg=bg, highlightbackground=fg_accent, highlightthickness=2)
frame.pack(fill="both", expand=True)

top = tk.Frame(frame, bg=bg)
top.pack(fill="x")
tk.Label(top, text="🍷 酒杯度数（左 · 中 · 右）", fg=fg_accent, bg=bg,
         font=("Microsoft YaHei", 12, "bold")).pack(side="left", padx=(10, 0), pady=(3, 0))
tk.Label(top, text="×", fg=fg_dim, bg=bg, font=("Consolas", 12, "bold"), cursor="hand2").pack(side="right", padx=8)

row = tk.Frame(frame, bg=bg)
row.pack(expand=True)
lbls = {}
for i, name in enumerate(("左", "中", "右")):
    cell = tk.Frame(row, bg=bg)
    cell.grid(row=0, column=i, padx=26)
    tk.Label(cell, text=name, fg=fg_dim, bg=bg, font=("Microsoft YaHei", 11)).pack()
    v = tk.Label(cell, text="·", fg="#ffe14d", bg=bg, font=("Consolas", 28, "bold"), width=4)
    v.pack()
    lbls[name] = v

status = tk.Label(frame, text="等待数据… 进入酒杯环节后自动显示", fg=fg_dim, bg=bg,
                  font=("Microsoft YaHei", 9))
status.pack(pady=(0, 4))


def close(e=None):
    root.destroy()


top.bind("<Button-1>", close)
root.bind("<Escape>", close)


def start_move(e):
    root.x = e.x
    root.y = e.y


def do_move(e):
    root.geometry(f"+{e.x_root - root.x}+{e.y_root - root.y}")


frame.bind("<Button-1>", start_move)
frame.bind("<B1-Motion>", do_move)
for w in (top,):
    w.bind("<Button-1>", start_move)
    w.bind("<B1-Motion>", do_move)


def tick():
    val_color, stale = "#ffe14d", False
    txt, mtime = "", 0
    for cand in CANDIDATES or [STATE]:
        try:
            txt = open(cand, "r", encoding="utf-8", errors="replace").read().strip()
            mtime = os.path.getmtime(cand)
            if txt:
                break
        except OSError:
            continue
    import time
    if txt and "," in txt and len(txt.split(",")) == 3:
        stale = (time.time() - mtime) > STALE_AFTER_S
        parts = txt.split(",")
        colors = {v: ("#ffe14d" if v != "-3" else "#7ee87e") for v in set(parts)}
        for name, val in zip(("左", "中", "右"), parts):
            c = colors.get(val, "#ffd6e8")
            lbls[name].config(text=val, fg=c if not stale else "#5a4a52")
        status.config(text=("数据更新于 %s（随换位自动刷新）" % time.strftime("%H:%M:%S", time.localtime(mtime)))
                      if not stale else "数据等待刷新中…（换位动画结束后自动更新）",
                      fg=fg_dim)
    else:
        for name in ("左", "中", "右"):
            lbls[name].config(text="·", fg="#4a3a42")
        status.config(text="等待数据… 进入酒杯环节后自动显示", fg=fg_dim)
    root.after(REFRESH_MS, tick)


tick()
if "--hidden-test" in sys.argv:
    pass
root.mainloop()
