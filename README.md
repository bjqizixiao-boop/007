# FPS 项目

这是一个基于 Godot 4 开发的第一人称射击（FPS）游戏项目，旨在为 Godot 社区中想要制作 FPS 游戏的开发者提供一个基础起点。

## 功能特性

1. 第一人称角色控制器，支持鼠标视角和移动。
2. 武器系统（当前为手枪）。
3. 换弹与空枪击发机制。
4. 瞄准（ADS）和检视动画。
5. 射线检测（Hitscan）武器系统。
6. 显示剩余弹药的 HUD。
7. 跟随玩家的队友 AI。
8. 程序化生成的房屋与可交互门。
9. 开放的扩展环境，便于后续贡献。

## 操作说明

| 操作 | 按键 |
|------|------|
| 移动 | W / A / S / D |
| 跳跃 | 空格 |
| 开火 | 鼠标左键 |
| 瞄准 | 鼠标右键 |
| 换弹 | R |
| 检视 | F |
| 交互 | E |
| 平板 / 核弹 | Q |
| 暂停 / 释放鼠标 | Esc |

## 演示

https://github.com/user-attachments/assets/9f729762-60f7-4c99-8dfa-f62edb01e430

## 项目结构

- `player.gd` — 第一人称玩家控制器与交互逻辑。
- `functions/main.gd` — 武器状态、射击、换弹和动画处理。
- `house/` — 程序化房屋生成与可交互门。
- `team_member.gd` — 队友跟随行为。
- `UI.gd`、`circleHUD.gd`、`nukeui.gd` — HUD 和 UI 控制器。

## 近期清理

为提升可维护性，已清理冗余代码：

- 删除未使用的脚本：`Camera.gd`、`node_3d.gd`、`nukeanim.gd`、`assets/the_tablet.gd`。
- 简化 `UI.gd` 弹药显示逻辑，移除空占位方法。
- 重构 `functions/main.gd`，使用提前返回替代嵌套的 `pass` 分支。
- 在 `player.gd` 中提取公共的 `_get_interactable()` 方法，消除重复的射线检测代码。

## 许可协议

代码采用 MIT 许可证。

所有资源采用 [Creative Commons (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/) 许可证。

## 致谢

无需署名，但非常感谢引用或提及本项目。
