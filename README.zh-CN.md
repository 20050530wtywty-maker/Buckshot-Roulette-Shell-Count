# 恶魔轮盘 · 弹药计数器

**[下载 Windows 中文版](https://github.com/20050530wtywty-maker/Buckshot-Roulette-Shell-Count/releases/latest/download/Buckshot-Roulette-Shell-Count-Windows-zh-CN.zip)** · [安装说明](#安装说明) · [反馈问题](https://github.com/20050530wtywty-maker/Buckshot-Roulette-Shell-Count/issues) · [English](README.md)

游戏右上角会显示还剩几发**实弹**和**虚弹**。你每用一次手机，计数下方就多一行提示，按倒数第几发记录。

## 游戏截图

![《恶魔轮盘》对局截图，右上角显示实弹 1 发、虚弹 1 发](shell-count-zh-CN.png)

右上角是本项目的弹药计数器。左上角的 [AI 助手](https://github.com/20050530wtywty-maker/Buckshot-Roulette-AI-Advisor) 是另一个独立 MOD，可以搭配使用，也可以只装计数器。

## 对局中的变化

| 游戏里发生了什么 | 右上角如何显示 |
| --- | --- |
| 重新装弹 | 红色显示实弹数，蓝色显示虚弹数。上一轮的手机提示清空。 |
| 开枪或用啤酒退弹 | 更新剩余弹数。如果这发子弹有标注，对应的提示随之消失。 |
| 你使用手机 | 等手机说完后再记录，每次单独占一行。对手的手机结果不会显示。 |
| 使用逆转器 | 弹数暂时保持原样，等开枪或退弹后再更新，避免提前暴露当前子弹的类型。 |

**为什么从后往前数？** 还剩 6 发时，手机说第 5 发是实弹，右上角就会写「倒数第二发是实弹」。即使中间又打了 3 发，这条提示仍然准确，不用自己重新数。

## 安装说明

1. 退出游戏，下载[中文版 ZIP](https://github.com/20050530wtywty-maker/Buckshot-Roulette-Shell-Count/releases/latest/download/Buckshot-Roulette-Shell-Count-Windows-zh-CN.zip) 或[英文版 ZIP](https://github.com/20050530wtywty-maker/Buckshot-Roulette-Shell-Count/releases/latest/download/Buckshot-Roulette-Shell-Count-Windows-en.zip)。
2. 在游戏目录以外的地方**全部解压**，打开解压后的文件夹，双击 `Setup.cmd`。
3. 输入 **1** 安装或更新。检查自动找到的 Steam 游戏目录，确认无误后按回车。
4. 从 Steam 启动游戏。第一轮装弹时，计数器就会出现在右上角。

如果没有自动找到游戏，在 Steam 库中右键《恶魔轮盘》，选择**管理 → 浏览本地文件**。打开 `Buckshot Roulette_windows`，将包含 `Buckshot Roulette.exe` 的文件夹路径粘贴到安装器中。

### 切换语言与卸载

- **切换语言**时，先退出游戏，再安装另一种语言的压缩包。也可以直接编辑游戏目录下的 `ShellCount\language.txt`，填入 `zh-CN` 或 `en`。这个设置只影响弹药计数器。
- **卸载**时，先退出游戏，再运行 `Setup.cmd`，选择 **2**。安装器会移除计数器的文件和 `override.cfg` 里的对应配置，保留其他 MOD 的配置。
- **移动过游戏目录**后，重新运行安装器并选择 **1**，就能更新加载路径。

## 兼容性

适用于 Windows 上的 Steam 版《恶魔轮盘》。已在 v2.2.0.6 上测试单人模式，并在本地模拟了联机房主和加入者的操作。尚未进行真人联网对局测试。

需要单独安装游戏本体。下载包仅包含弹药计数器、安装器和使用说明。
