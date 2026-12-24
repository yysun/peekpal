# PeekPal

[English](README.md) · **简体中文**

**不用来回切换聊天窗口，也能知道 AI 编程助手在忙什么。**

把 PeekPal 放在 Mac 的副屏上，就能实时查看 Claude Code 和 Codex Desktop 的工作进度。命令有没有报错，任务做完了没有，瞥一眼就知道。离开一会儿再回来，可以先读几行摘要，也可以回放刚才的过程。

[先看演示](#先看演示) · [查看自己的项目](#查看自己的项目) · [回放错过的进展](#回放错过的进展)

![Voyage 中，飞船掠过一颗带光环的行星，前方浮现新的项目标题](docs/voyage-commit.jpg)

*这颗带光环的行星代表一次 Git 提交。飞船前方的标题概括了项目的最新进展。*

## 用 PeekPal 技能查看项目

在 macOS 上[使用 PeekPal 技能](docs/skill.md#install)，然后告诉 Codex「用 $peekpal 观察当前项目」，或在 Claude Code 中输入 `/peekpal`。在右下角切换 Plane、Voyage、Kart 或 Living Type，也可以直接输入 `$peekpal voyage`。窗口会跟踪当前工作目录下的本地 Claude Code 和 Codex Desktop 会话，可回放最近一小时、一天或一周的活动。进度消息可能显示在屏幕上。关闭窗口即可停止观察。技能自动准备 Godot，无需 Node.js 或 Ollama。下方是独立的终端使用方式。

如需本地短标题，请点击视图菜单旁边的 **No Ollama**，选择已安装的聊天模型。启用后，Codex 会话中最近的用户请求、进度消息、最终答复、活动统计和上一版摘要会发送给本机的 Ollama，不包含 Claude Code 会话。启用后，技能会按项目和 Codex 账号将最新摘要保存在 `~/.peekpal/skills/` 下的私有 JSON 文件中。没有可用的 JSON 时，技能会以只读方式从服务器的 SQLite 数据库读取一次项目摘要，其中可能包含其他账号或智能体的内容。缺少项目背景时还会发送项目名和 README 摘录。选择 **No Ollama** 可恢复原文。

## 实时动态

**Voyage** 把一次编程会话变成一段太空航程。每次调用工具，都会有一颗星亮起。红星表示这次调用失败了。

| 助手正在工作 | 项目摘要已更新 |
| --- | --- |
| ![Claude 正在执行命令，飞船引擎拖出两道明亮的尾迹](docs/voyage-active.jpg) | ![引擎变暗，新标题旁出现四颗标有名称的星星](docs/voyage.jpg) |
| 引擎亮起，左上角显示 Claude 正在执行命令。 | 引擎渐渐暗下来。新标题旁的每颗星都对应摘要中的一个主题。 |

拖动画面可以回头看走过的路线。滚动鼠轮或在触控板上双指缩放，就能把视角拉远。双击回到飞船后方。

**Kart** 把编程会话变成一场卡通公园里的赛车。每个正在执行的任务是一辆车：橙色是 Claude，蓝色是 Codex。每次调用工具，赛车就会撞碎一个玻璃方块；每次提交代码，路边就会立起一座金杯。

![Kart 中，橙色赛车正要撞碎玻璃方块，上方是立体标题](docs/kart.jpg)

**Plane** 带你绕着一颗小小的地球飞行。每个正在执行的任务是一架飞机，多个任务会编队同行。每次调用工具，翼尖的尾迹就会变色；调用失败会变成一团雷雨云；每次提交代码，都会升起一个热气球。

![Plane 中，橙色飞机在立体标题下拖着彩色尾迹，前方有两架蓝色飞机和一个热气球](docs/plane.jpg)

想看具体改了什么、还有哪些问题没解决？切换到 **Living Type**，按主题阅读进展。内容更新时，改动过的句子会散成光点，再重新聚成文字，其他段落留在原位。

![Living Type 按主题列出已完成的改动和待解决的问题，底部用红色标出失败的命令](docs/living-type.jpg)

## 先看演示

跟着一段示例对话，看看命令执行失败后，助手如何重试并提交代码。演示不会读取你的聊天记录，也不会调用模型。

在 Mac 上安装 Git 和 [Node.js 22.15 或更高版本](https://nodejs.org/)，把 [Godot 4.8](https://godotengine.org/download/macos/) 放进“应用程序”文件夹。打开“终端”，粘贴并运行下面的命令，下载 PeekPal、导入场景素材并启动 Voyage。

```sh
git clone https://github.com/yysun/peekpal.git "$HOME/peekpal"
cd "$HOME/peekpal"
/Applications/Godot.app/Contents/MacOS/Godot --headless --path clients/voyage --import
npm run show:godot-space
```

关闭 Voyage 窗口，再用 Living Type 看同一个任务。

```sh
cd "$HOME/peekpal"
npm run show:godot
```

## 查看自己的项目

每个窗口只显示一个项目，但 PeekPal 会保存本机所有受支持项目的[使用记录](#使用记录)。以下步骤假设你已按上面的说明将 PeekPal 下载到 `~/peekpal`。

### 1. 配置本地摘要模型

这一步只需做一次。安装并启动 [Ollama](https://ollama.com/)，然后下载用于在 Mac 上生成项目摘要的模型。

```sh
ollama pull gemma4:e4b
```

### 2. 在编程助手使用的项目目录里启动 PeekPal

在终端中进入你想查看的项目目录。如果使用 Codex Desktop，请确保当前目录与工作区目录完全一致。运行下面的命令，保持这个终端窗口打开。

```sh
node "$HOME/peekpal/bin/peekpal.js" serve
```

### 3. 选择查看方式

新开一个终端标签页，进入**同一个项目目录**。从下面选一种界面，运行对应的命令。

**Voyage**

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/clients/voyage" -- --project="$(pwd -P)"
```

**Kart**（第一条命令只需运行一次）

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path "$HOME/peekpal/clients/kart" --import
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/clients/kart" -- --project="$(pwd -P)"
```

**Plane**

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/clients/plane" -- --project="$(pwd -P)"
```

**Living Type**

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/godot" -- --project="$(pwd -P)"
```

### 4. 让助手做个任务

试着让助手运行一项测试并解释结果。屏幕上会先显示实时动态。等到有了值得记录的进展，本地模型才会更新摘要标题。

首次启动时，PeekPal 会等待新消息。下次打开时，它会先显示上次保存的摘要。

**停止运行时**，先关闭显示窗口，再回到第一个终端按 **Ctrl+C**。

## 回放错过的进展

再次打开 PeekPal 时，它会自动回放你上次离开后的工作，最多回看一周。没有活动的时段会快进。Git 变动只在实时画面中显示，所以回放里看不到代表提交的行星。提交特效覆盖同一本地仓库的所有工作树。旁白和未提交的改动仅限当前项目。

- 按 **1**、**2** 或 **3**，分别回放最近一小时、一天或一周。
- 按**空格键**暂停或继续回放。
- 按 **Esc** 回到实时画面。

## 使用记录

PeekPal 会将对话片段发送给这台 Mac 上的 Ollama。生成第一份摘要时，它还可能读取项目的 README。重要信息请回到原始对话中核实。

启动和回放时，PeekPal 会把用量统计、时间戳、模型名称、项目路径、聊天文件路径和生成的摘要保存在 `~/.peekpal/usage.sqlite`。这个数据库不保存原始对话或命令。**请妥善保管这个文件。** 摘要可能包含敏感信息，删除原始对话后，已保存的摘要仍可能保留。

<details>
<summary>按项目查看耗时、Token 用量、工具调用失败次数和预估费用</summary>

```sh
cd "$HOME/peekpal"
npm run --silent export
npm run --silent report
```

费用按公开的 API 价格估算，实际订阅费用可能不同。

</details>

## 常见问题

- **提示连接已断开？** 检查第一个终端里的服务是否仍在运行，并确认两个终端都在同一个项目目录下启动。
- **看不到助手的动态？** Claude Code 会计入子目录中的活动。Codex Desktop 则将不同的 Git 工作树和子目录视为独立项目。PeekPal 会跳过子代理、托管在 ChatGPT 中的对话，以及混有多个账号记录的 Codex 项目。
- **有动态，摘要却没更新？** Codex 在工具执行结束后才记录这次调用。仅有工具调用不会触发摘要更新。先等助手回复。如果摘要仍未更新，请检查服务端的报错信息，并运行 `ollama list` 确认已安装 `gemma4:e4b`。

[Voyage 操作指南](clients/voyage/README.md#move-around) · [Kart 说明](clients/kart/README.md)（英文） · [Plane 说明](clients/plane/README.md)（英文） · [Living Type 回放说明](clients/living-type/README.md#replay) · [终端命令与技术参考](docs/reference.md)（英文）
