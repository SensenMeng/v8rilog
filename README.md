# v8rilog · 8R 快判

> 别人用 FPGA 做 CPU，我用 FPGA 判断该不该诶。

**看到 `8r8`，你会诶吗？**

给你两秒钟。左键诶，右键不诶。

答案是左键。把题目换成 `88r`，就得按右键了。

v8rilog 是一个跑在 EGO1 FPGA 上的单人反应游戏。插上鼠标，八位数码管负责出题和记分，八颗 LED 负责倒计时。每局从 64 道题中抽 16 道，不重复。满分就能拿到最高等级 **L8 · 诶帝**。

## 怎么判

从右往左读，跳过普通数字。第一个遇到的有效单位决定答案。

| 单位 | 回应 | 按键 |
| --- | --- | --- |
| `8` | 诶 | 左键 |
| `2`、`r`、`nb`（曼巴）、`Jb`（几把） | 不诶 | 右键 |
| 全题没有有效单位 | 不诶 | 右键 |

试试这四道题，点开看答案。

<details>
<summary><code>2800</code>　<code>1970</code>　<code>nb8</code>　<code>8Jb</code></summary>

- `2800` 诶。跳过两个 0，先看到 8。
- `1970` 不诶。没有有效单位。
- `nb8` 诶。8 在曼巴右边。
- `8Jb` 不诶。几把在 8 右边。

</details>

规则背景见[《8R 规则与 8R 修行体系》](https://msensen.top/blog/post-13/)。本作采用 v2.3 末位裁决规则，只使用数码管能表达的一小组符号。

## 上板开玩

使用 EGO1（Artix-7 `xc7a35tcsg324-1`，100 MHz），通过 JTAG 下载程序，鼠标接板上 J4。构建步骤见下文。

1. SW0 拨下。右屏显示 `----` 时移动几下鼠标，等它就绪。
2. SW1 拨下选 `FrEE` 练习，拨上选 `2S` 两秒挑战。数码管上的 S 看起来像 5。
3. 单击左键开局，松开后再答题。左屏出题，右屏的 `03.02` 表示第 3 题、已得 2 分。限时模式每 250 毫秒熄灭一颗灯。
4. 每题答对得 1 分。反馈停留 0.9 秒，`P` 表示正确，`F` 表示错误或超时。后面的 `A` 或 `n` 是标准答案，分别代表诶和不诶。
5. 看到 `End L816` 就是 8 级、16 分。左键再来一局，中键随时回大厅。换鼠标后可把 SW0 拨上再拨下重新握手。

## 八个修行境界

结算画面中，L 后面的一位是等级，最后两位是得分。

| 等级 | 境界 | 得分 |
| --- | --- | --- |
| L1 | 诶童 | 0–2 |
| L2 | 诶徒 | 3–4 |
| L3 | 诶师 | 5–6 |
| L4 | 大诶师 | 7–9 |
| L5 | 诶宗 | 10–11 |
| L6 | 诶尊 | 12–13 |
| L7 | 诶圣 | 14–15 |
| L8 | 诶帝 | 16 |

## 仿真、构建与下载

想直接玩？从 [Releases](https://github.com/SensenMeng/v8rilog/releases) 下载适用于上述 EGO1 的 `top_8r.bit`，在 Vivado Hardware Manager 中连接开发板，选择 **Program Device** 并加载该文件即可。

已用 Windows 和 Vivado 2018.3 验证。建议将仓库放在纯英文路径。确保 Vivado 在 PATH 中，或安装在 C 盘或 D 盘的 Xilinx 默认目录。在仓库根目录用 PowerShell 依次执行，每步成功后再运行下一步。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/run_sim.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/run_build.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/run_program.ps1
```

仿真应输出 `ALL TESTS PASSED`。构建生成 `build/top_8r.bit`。最后一步会通过 JTAG 替换开发板当前运行的配置，断电后失效。

## 源码导航

| 文件 | 用途 |
| --- | --- |
| `rtl/top_8r.sv` | 顶层连线与数码管扫描 |
| `rtl/game8r.sv` | 题库、抽题、倒计时、判分与结算 |
| `rtl/ps2_host.sv`、`rtl/ps2_mouse.sv` | PS/2 收发、握手和主动上报兼容模式 |
| `constraints/ego1_8r.xdc` | EGO1 引脚和时钟约束 |
| `tb/tb_game8r.sv` | 游戏状态机仿真 |
| `scripts/cards.py` | 用 Python 3 生成题库，仅改题时需要 |

题库已写入 RTL。想换题时，修改 `scripts/cards.py` 中的题目列表并运行 `python scripts/cards.py`，再检查 `rtl/game8r.sv` 的变化。题面最多占四位，新增符号还需要在顶层补充数码管字形。

## 许可证

[MIT](LICENSE) © 2026 SensenMeng
