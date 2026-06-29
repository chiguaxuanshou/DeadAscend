# Dead Ascend — Code Wiki

> 一个手绘风格的 2D 指向点击式 (point-and-click) 冒险游戏，基于 Qt/QML + JavaScript 实现，C++ 仅占极小比例（~3%），其余 ~97% 为 QML/JavaScript。

- **项目主页**：<https://github.com/larpon/DeadAscend>
- **开发者**：Black Grain Games（Lars Pontoppidan）
- **当前版本**：`1.1.3`（`App/App.pro` 中 `VERSION`）
- **首发年份**：2016–2017
- **平台**：Linux / macOS / Windows / Android / iOS
- **依赖框架**：[Qak（QML Aid Kit）](https://github.com/larpon/qak) + [QtFirebase](https://github.com/larpon/QtFirebase)（仅在 Android/iOS 提供 Analytics + AdMob）

---

## 目录

1. [项目概览](#1-项目概览)
2. [仓库目录结构](#2-仓库目录结构)
3. [构建系统与运行方式](#3-构建系统与运行方式)
4. [依赖关系](#4-依赖关系)
5. [C++ 源码（~3%）](#5-c-源码3)
6. [QML 引擎核心（~97%）](#6-qml-引擎核心97)
   - 6.1 [App 单例与全局事件总线](#61-app-单例与全局事件总线)
   - 6.2 [Core：游戏总控](#62-core游戏总控)
   - 6.3 [Modes / Mode：状态机](#63-modes--mode状态机)
   - 6.4 [Game：场景加载与对象管理](#64-game场景加载与对象管理)
   - 6.5 [Object / Area / Switch / AnimatedArea：可交互元素](#65-object--area--switch--animatedarea可交互元素)
   - 6.6 [Inventory / ObjectStore：物品栏与持久化](#66-inventory--objectstore物品栏与持久化)
   - 6.7 [DropSpot：拖放区](#67-dropspot拖放区)
   - 6.8 [MusicPlayer / SoundBank：音频](#68-musicplayer--soundbank音频)
   - 6.9 [JSONReader / Statistics / EditorOverlay：辅助工具](#69-jsonreader--statistics--editoroverlay辅助工具)
   - 6.10 [菜单与界面（menus / Pause / About / Credits / ConfirmDialog / TextButton）](#610-菜单与界面)
   - 6.11 [场景实现（scenes/）](#611-场景实现scenes)
7. [资源系统与资源打包](#7-资源系统与资源打包)
8. [本地化（i18n）](#8-本地化i18n)
9. [数据驱动：Tiled 地图 + scenes.json](#9-数据驱动tiled-地图--scenesjson)
10. [键盘 / 调试快捷键](#10-键盘--调试快捷键)
11. [平台集成（Android / iOS / macOS）](#11-平台集成android--ios--macos)
12. [常见扩展点](#12-常见扩展点)

---

## 1. 项目概览

### 故事背景
玩家被僵尸群追赶逃到旧无线电塔，**只能向上爬升**——逐层解决谜题（点亮手电、把桶打补丁、给瓶子配药、修复电梯等）最终获救。

### 核心特性
- **手绘美术风格**：~3000+ 张 PNG 精灵 + 序列帧动画。
- **单关卡世界**：9 个连续场景（0–8 + Tutorial），通过 `goToScene()` 串联。
- **物品栏系统**：可拾取、可组合（combine）、可拖放到场景中触发事件。
- **多语言**：英语（默认）/ 西班牙语 / 丹麦语 / 荷兰语（运行时切换）。
- **跨平台**：同一份 QML 代码，编译目标覆盖桌面、移动端。
- **数据驱动**：场景中的对象位置 / 属性 / 描述来自 `assets/scenes/scenes.json`（由 Tiled 导出）。
- **可选广告 / 分析**：仅当 `QTFIREBASE_BUILD_ADMOB` 启用且平台为 iOS/Android 时构建时引入。

### 架构一句话总结
> `main.cpp` 注册三个 C++ 类型 → 启动 `QQmlApplicationEngine` → 加载 `main.qml` → `Core.qml` 持有全局模式 (`Modes`) → 模式切换在 `menus/Main.qml`、`Game.qml`、`Credits.qml`、`About.qml` 之间 → `Game.qml` 通过 `scenes/<n>.qml` 加载场景并用 `scenes.json` 注入对象。

---

## 2. 仓库目录结构

```
/workspace
├── DeadAscend.pro              # 顶层 qmake subdirs 模板
├── gitversion.pri              # 由 git tag 推导 VERSION/GIT_VERSION
├── LICENSE
├── README.md
│
├── App/                        # 真正的可执行项目
│   ├── App.pro                 # 子项目 pro 文件
│   ├── main.cpp                # 应用入口（C++）
│   ├── main.qml                # QML 入口（QGuiApplication + Qak）
│   ├── assets.pri              # 自定义 make target: assetsrcc
│   ├── assets.qrc              # 资源清单（所有 PNG/WAV/JSON）
│   ├── base.qrc                # QML 源码资源清单
│   ├── json.qrc                # scenes.json 的独立 qrc
│   ├── music.qrc               # 背景音乐 qrc
│   ├── translations.qrc        # .qm 文件
│   ├── deployment.pri          # install 规则
│   │
│   ├── src/                    # C++ 源码（~3%）
│   │   ├── fileio.h / .cpp     # QML 可见的简易文件 I/O
│   │   ├── fpstext.h / .cpp    # QQuickPaintedItem FPS 计数器（未在 main.qml 使用，预留）
│   │   └── languageswitcher.h / .cpp # QTranslator 动态切换语言
│   │
│   ├── qml/                    # 引擎核心（~97% QML/JS）
│   │   ├── qmldir              # 声明 App 为 singleton
│   │   ├── App.qml             # 全局单例（事件总线 / 资源解析 / 日志 / 翻译）
│   │   ├── Core.qml            # 总控（modes / sounds / view / 全局快捷键）
│   │   ├── Modes.qml           # 模式容器
│   │   ├── Mode.qml            # 单个模式（带 enter/leave 信号）
│   │   ├── Game.qml            # 游戏主逻辑
│   │   ├── Object.qml          # 可拾取对象
│   │   ├── Area.qml            # 可点击区域
│   │   ├── Switch.qml          # 开关
│   │   ├── AnimatedArea.qml    # 带 ImageAnimation 的 Area
│   │   ├── Inventory.qml       # 物品栏
│   │   ├── ObjectStore.qml     # 通用键值存储
│   │   ├── DropSpot.qml        # DropArea 容器
│   │   ├── MusicPlayer.qml     # MediaPlayer 包装
│   │   ├── JSONReader.qml      # 通过 FileIO 解析 JSON
│   │   ├── Statistics.qml      # 通用统计键值存储
│   │   ├── EditorOverlay.qml   # 调试用：可视化绘制矩形
│   │   ├── ConfirmDialog.qml   # 通用确认弹窗
│   │   ├── TextButton.qml      # 文本按钮（带跳跃动画）
│   │   ├── About.qml
│   │   ├── Credits.qml
│   │   ├── menus/
│   │   │   ├── Main.qml        # 主菜单
│   │   │   └── Pause.qml       # 暂停菜单
│   │   └── scenes/
│   │       ├── Base.qml        # 场景基类
│   │       ├── 0.qml … 8.qml   # 9 个真实关卡
│   │       └── Tutorial.qml    # 新手教学
│   │
│   ├── assets/                 # 资源（PNG/WAV/JSON/字体）
│   │   ├── fonts/              # Amatic SC + Open Sans
│   │   ├── scenes/             # 场景背景 PNG + scenes.json
│   │   ├── sounds/             # 音效 + Bensound 背景音乐
│   │   ├── sprites/            # 大量精灵（按主题目录分类）
│   │   ├── flags/              # 4 国国旗
│   │   └── *.png               # 顶层 UI（logo / menu_button / messagebox …）
│   │
│   ├── platforms/              # 平台原生工程资源
│   │   ├── android/            # gradle / AndroidManifest / res / icons
│   │   ├── ios/                # Info.plist / icons / LauncherScreen.xib
│   │   └── macos/              # Info.plist.in
│   │
│   └── translations/           # 翻译 .ts / .qm
│
├── scenes/
│   └── scenes.tmx              # Tiled 地图编辑器源文件（导出为 scenes.json）
│
├── gfx/                        # 营销/品牌资源（splash、icon、logo）
├── sbin/
│   └── translation.py          # 从 scenes.json 抽取 description 到 Extra.qml
├── extensions/                 # 占位，需要 git clone 拉取 Qak / QtFirebase
└── docs/
    ├── Translations.md         # 翻译流程
    └── img/                    # README 截图
```

---

## 3. 构建系统与运行方式

### 3.1 qmake 工程

- **顶层** [`DeadAscend.pro`](file:///workspace/DeadAscend.pro)：仅 1 个子项目 `App`，`CONFIG += ordered`。
- **子项目** [`App/App.pro`](file:///workspace/App/App.pro)：
  - `QT += qml quick multimedia` + `widgets`（桌面端）
  - `CONFIG += c++11`
  - `include(deployment.pri)` — `make install` 路径规则
  - `include(../extensions/qak/qak.pri)` — Qak 集成
  - `include(../extensions/QtFirebase/qtfirebase.pri)` — 仅启用 `analytics admob`
  - `include(assets.pri)` — 引入 `make assetsrcc` 自定义 target
  - `include(../gitversion.pri)` — 注入 `VERSION` / `GIT_VERSION` 宏

### 3.2 Qt Creator 方式
1. `git clone https://github.com/larpon/DeadAscend.git`
2. 在 `extensions/` 内 `git clone` `qak` 与 `QtFirebase` 两个依赖
3. Qt Creator 打开 `DeadAscend.pro`
4. **必须**为当前 Build Profile 添加自定义 Build Step：
   - **Command**：`/usr/bin/make`
   - **Arguments**：`assetsrcc`
   - **Working dir**：`%{buildDir}/App`
   - （即在 build 阶段先生成 `assets.rcc` 二进制资源包）
5. 选 Kit → Run

### 3.3 命令行方式
```bash
cd /path/to/DeadAscend
qmake -r "BIN_DIR=/usr/bin" "ASSETS_DIR=/usr/share/deadascend"
make assetsrcc -C App          # 编译资源
make                           # 编译
make install                   # 安装到 BIN_DIR / ASSETS_DIR
./App/DeadAscend               # 运行
```

### 3.4 自定义 Make Target `assetsrcc`
由 [`App/assets.pri`](file:///workspace/App/assets.pri) 定义：
```qmake
assetsTarget.target = assetsrcc
assetsTarget.output = $$ASSETS_OUT/assets.rcc
assetsTarget.depends = $$PWD/assets.qrc $$PWD/music.qrc
assetsTarget.commands = $$[QT_HOST_BINS]/rcc -binary -no-compress \
                        -o $$assetsTarget.output $$assetsTarget.depends
```
最终在运行时通过 `QResource::registerResource()` 把 `assets.rcc` 挂到 `qrc:///`。

### 3.5 资源路径解析
[`App/main.cpp`](file:///workspace/App/main.cpp#L66-L82)：
- Android：`assets:/assets.rcc`（apk 内）
- 桌面：`ASSETS_DIR` 编译宏 → 退回到 `applicationDirPath()/assets.rcc`

---

## 4. 依赖关系

### 4.1 外部（构建时必须拉取）
| 名称 | 来源 | 角色 |
|------|------|------|
| **Qt 5**（Qml / Quick / Multimedia / Widgets） | qt.io | 运行时 |
| [**Qak**](https://github.com/larpon/qak) | `extensions/qak` | 提供 `Entity` / `Store` / `SoundBank` / `ImageAnimation` / `Log` / `Resource` 等 QML 扩展 |
| [**QtFirebase**](https://github.com/larpon/QtFirebase) | `extensions/QtFirebase` | 接入 Google Firebase C++ SDK。**仅** Analytics + AdMob 模块被启用（`QTFIREBASE_CONFIG += analytics admob`） |

### 4.2 内部模块依赖
- C++ ↔ QML：仅 3 个注册类型：
  - `FileIO 1.0` ([`main.cpp:11`](file:///workspace/App/main.cpp#L11)) — 给 `JSONReader.qml` 读 JSON
  - `FPSText 1.0` ([`main.cpp:12`](file:///workspace/App/main.cpp#L12)) — `QQuickPaintedItem` 帧率计数器（预留在代码中）
  - `LanguageSwitcher 1.0` ([`main.cpp:13`](file:///workspace/App/main.cpp#L13)) — 通过 `QTranslator` 动态切换 .qm
- QML 单例：仅 `App`（[`App/qml/qmldir`](file:///workspace/App/qml/qmldir)）。
- 上下文属性（`engine.rootContext()->setContextProperty`）：
  - `version`, `gitVersion`, `qakVersion`, `qakGitVersion`, `qtFirebaseVersion`, `qtFirebaseGitVersion`, `qtVersion`
  - `debugBuild`, `adBuild`

---

## 5. C++ 源码（~3%）

### 5.1 `FileIO` — 文件读写
**文件**：[`App/src/fileio.h`](file:///workspace/App/src/fileio.h) / [`.cpp`](file:///workspace/App/src/fileio.cpp)
- Q_PROPERTY `source`（读写）
- Q_INVOKABLE：`read()`、`write(data)`
- 实现：将 `qrc://` 替换为 `:`、`file://` 替换为空，使路径可用于 `QFile`。
- **用途**：被 [`App/qml/JSONReader.qml`](file:///workspace/App/qml/JSONReader.qml) 用来加载 `scenes/scenes.json`。

### 5.2 `FPSText` — 帧率计数
**文件**：[`App/src/fpstext.h`](file:///workspace/App/src/fpstext.h) / [`.cpp`](file:///workspace/App/src/fpstext.cpp)
- 继承 `QQuickPaintedItem`
- `paint()` 中刷新 FPS（基于 1 秒滚动窗口）
- 已被注册到 QML，但当前 UI 中没有实例化（`App.pro` 仍编译它以便保留 API）。

### 5.3 `LanguageSwitcher` — 动态语言切换
**文件**：[`App/src/languageswitcher.h`](file:///workspace/App/src/languageswitcher.h) / [`.cpp`](file:///workspace/App/src/languageswitcher.cpp)
- 构造时尝试加载系统 locale 的 `DeadAscend_<lang>.qm`
- `Q_INVOKABLE bool selectLanguage(QString language)`：支持 `es` / `da` / `nl`；其它（如 `en`）移除 translator 回到默认
- Q_PROPERTY `switched`（= `languageSwitch` = `ls` = `update`）：`App.qml` 把它绑定到 `App.lst`，并由 QML 中 `text: App.lst + qsTr("...")` 模式来强制重绘所有翻译文本
- 触发信号 `languageChanged()`，配合 `App.lst` 重读 `qsTr()`。

---

## 6. QML 引擎核心（~97%）

### 6.1 App 单例与全局事件总线
**文件**：[`App/qml/App.qml`](file:///workspace/App/qml/App.qml)（`pragma Singleton`）

主要能力：
- `dbg` / `useAds` / `paused`：运行时调试标志与广告开关
- `event` — 简易发布订阅：
  ```qml
  App.event.sub('topic', handler)
  App.event.pub('topic', event)
  ```
  当前被 `Analytics` 用来订阅 `game/object/clicked` 事件并上报 Firebase。
- `getAsset(path)`：跨平台资源路径解析（Android 用 `qrc://`，iOS 处理 `.aac` 用 `file://` 沙箱路径，其他用 `Qak.resource.url`）
- `language` 属性 + `lst` 别名 → 切换语言时强制 `qsTr()` 重译
- 日志门面：`log/debug/warn/info/error()` 内部委托给 `Qak.Tools.Log`
- `serialize()` 工具函数（来自 Nikita Krupenko 的 BBCode/JSON 序列化器），用于调试输出
- `eTr(input)`：先尝试 `qsTr()`，若未翻译再尝试 `qsTranslate("fromEditor", input)`，从而兼容 Tiled 导出的描述

### 6.2 Core：游戏总控
**文件**：[`App/qml/Core.qml`](file:///workspace/App/qml/Core.qml)

| 子项 | 作用 |
|------|------|
| `modes` (`Modes`) | 顶层状态机 |
| `pauses.user` / `pauses.system` | 用户按 P 暂停 / 系统焦点离开 |
| `mutes.{music,sfx,user,system}` | 静音逻辑合成 |
| `colors` / `fonts` | 主题色 + 字体加载器 |
| `soundEffects` (`SoundBank`) | 集中注册所有全局 SFX |
| `musicPlayer` | 全局背景乐（Bensound "Ofelia's Dream"） |
| `view` (`Qak.View`) | 带 letterbox 抗锯齿的 1100×660 视口 |
| `menuLoader` / `gameLoader` / `creditsLoader` / `aboutLoader` | 各 `Loaders`，依据 `modes.mode` 显示 |
| `loadingScreen` | 启动加载圈 |
| `EditorOverlay` | 按 `E` 键开启的调试编辑器 |
| `goBack` / `onBack` / `backQueue` | 简易返回栈 |
| `reset()` | 清空 `Store` + `Qak.resource` 数据目录 |
| 全局 `Keys.onReleased` | 快捷键（见 §10） |
| `adTimer` | 5 分钟弹一次插屏广告 |

#### 模式定义（`Modes` 内嵌）
| name | onEnter | onLeave |
|------|---------|---------|
| `menu` | 显示主菜单 | 隐藏 |
| `game` | 显示 Game、隐藏广告、注册 back→menu | 隐藏、显示广告 |
| `game-tutorial` | 同上，初始场景为 `Tutorial` | 同上 |
| `credits` | 显示 Credits | 隐藏 |
| `about` | 显示 About | 隐藏 |
| `end-credits` | 直接 goBack、显示 Credits | 隐藏 |
| `quit` | `Qt.quit()` | — |

### 6.3 Modes / Mode：状态机
**文件**：[`App/qml/Modes.qml`](file:///workspace/App/qml/Modes.qml) + [`Mode.qml`](file:///workspace/App/qml/Mode.qml)

- `Modes.set(name)` 调用 `previousMode.leave()` 再 `mode.enter(previousMode)`
- `Mode` 自身是一个 `Item`，提供 `enter(prev)` / `leave` 信号
- `when: true` 可作为声明式开关（自动回到上一级）
- `Core.qml` / `Game.qml` 各自有自己的 `Modes` 实例（嵌套作用域）

### 6.4 Game：场景加载与对象管理
**文件**：[`App/qml/Game.qml`](file:///workspace/App/qml/Game.qml)

是整个游戏的最大脚本文件，重要属性 / 方法如下：

| 名称 | 类型 | 用途 |
|------|------|------|
| `currentScene` | string | 当前场景名（"0" … "8" / "Tutorial"） |
| `sceneData` | var | 来自 `scenes.json` 的全局对象缓存 |
| `staticObjects` | var | 关卡画布上的固定对象（scene canvas 派生） |
| `dynamicLoaded` | var | 通过 `spawnObject()` 动态生成的对象 |
| `objectBlacklist` | var | 已销毁/已拾走不可再生的对象 |
| `objectSpawnlist` | var | 跨场景需"重新孵化"的对象 |
| `flaskMixer{Blue,Purple,Green,Red}Level` | int | 颜色药瓶水位 |
| `flasksCorrect` | readonly bool | 当各水位=6/1/1/4 时为真，触发"GO!" |
| `fuelCellCharged` / `fuelCellConnected` | bool | 燃料电池状态 |
| `button8dropped` | bool | 第 8 层按钮是否就位 |
| `elevatorPanel` | Entity | 覆盖全屏的电梯面板 UI |

#### 关键流程

1. **启动** ([`Component.onCompleted`](file:///workspace/App/qml/Game.qml#L180-L199))
   - 矫正 `currentScene`
   - `store.load()` 恢复关卡全局变量
   - 教学模式下使用 `inventoryTutorial`（`persistent=false`）
2. **场景切换** `goToScene(name)`
   - 显示加载幕
   - 销毁 `dynamicLoaded` 中的对象
   - 停用 `sceneLoader`，由 `sceneLoadDelayed` 定时器延迟 500 ms 后启用 → 触发 `loadScene()`
3. **`loadScene()`**
   - 读取 `scenes.json`（首次后缓存）
   - 找到 `layers[i].name == currentScene` 的对象层
   - 对每个对象执行"标准化"：
     - 把 `properties` 拍平到对象本身
     - Tiled y 坐标从左下 → 左上
     - `type === "Object"` 时打上 `scene` 标签
     - 解析 `combines` JSON 字符串 → `keys`
     - 用 `tileId` 解析 `itemSource`
     - 解析 `sounds` / `soundMap` / `description`
   - 调 `initializeObjects()`
4. **`initializeObjects()`**
   - 收集画布上的 `staticObjects`
   - 已在磁盘上保存状态的 `staticObject` 跳过覆盖（关键：保证 `Store` 持久化不被覆盖）
   - 不在 `staticObjects` 中的对象 → `spawnObject()`
   - 遍历 `inventory.contents`，把持有但当前不在场景中的对象"动态孵化"以保证跨场景跟随
   - 遍历 `objectSpawnlist` 重新孵化"应存在但本场景未定义"的对象
5. **`spawnObject(object, onSpawned)`**
   - 黑名单过滤
   - 根据 `type` 选择 `objectComponent` 或 `areaComponent`
   - 调用 `Incubate.now(component, scene.canvas, attrs, cb)` 异步实例化
   - 把实例放到 `dynamicLoaded[name]`，并调 `onSpawned`
6. **`goToScene()` 与 `setText()`** 是其它场景最常用的两个 API

#### 关键信号（外部可订阅）
```qml
signal objectReady(object)
signal objectDragged(object)
signal objectDropped(object)
signal objectCombined(object, otherObject)
signal objectClicked(object)
signal objectReturned(object)
signal objectTravelingToInventory(object)
signal objectAddedToInventory(object)
signal objectRemovedFromInventory(object)
```
`Base.qml` 内通过 `Connections` 把这些信号重新广播给当前场景。

#### 全局组合（`onObjectCombined`）
- `bucket + bubblegum` → 生成 `bucket_patched`（修补后的水桶）

#### 内部组合 / 持久化状态
- `Store { id: store; name: "game" }` 保存所有跨场景变量：黑名单/孵化列表/药水水位/电梯状态/燃料电池状态/帮助次数
- 每个对象内嵌的 `Store { name: "objects/<name>" }` 保存其 `x/y/z/state/at/scene/...`

### 6.5 Object / Area / Switch / AnimatedArea：可交互元素

#### `Object.qml` — 可拾取物品
**文件**：[`App/qml/Object.qml`](file:///workspace/App/qml/Object.qml)
- 继承 `Qak.Entity`（提供 `clickable` / `draggable` / `mover` / `state` / `Drag.source`）
- `itemSource`（完整图） + `iconSource`（背包内缩小图；通过 `guessIcon()` 自动尝试 `xxx_icon.png`）
- `state: "dragged" | "inventory" | "scene"`
- `at` / `_at`：追踪当前位置；`at` 决定是显示原图还是背包图
- `onClicked` 默认 `addToInventory()`（可被 `autoInventory: false` 关闭）
- 拖放通过 `Object` 自身的 `Drag.keys: [ 'inventory', name ]`，接收方 `DropSpot` 必须声明 `keys: [...]`
- `play(tag)` 智能播放声音：先查 `soundMap` 映射，再查 `sounds` 字典，最后回退到 `add`
- 自己的 `Store` 自动保存几何和 `at` 字段
- `inInventory` 改变时自动切换 `source = iconSource`

#### `Area.qml` — 可点击区域（不可拖）
**文件**：[`App/qml/Area.qml`](file:///workspace/App/qml/Area.qml)
- 包含矩形 `MouseArea` + 圆形 `RoundMouseArea`（`round: true` 时切换）
- 包含 `DebugVisual` 调试可视化
- 也支持 `description` 数组 → 自动 `game.setText()`

#### `Switch.qml`
**文件**：[`App/qml/Switch.qml`](file:///workspace/App/qml/Switch.qml)
- 继承 `Area`；提供 `active`、`onSource` / `offSource` 图片切换
- 点击翻转 `active`

#### `AnimatedArea.qml`
**文件**：[`App/qml/AnimatedArea.qml`](file:///workspace/App/qml/AnimatedArea.qml)
- 继承 `Qak.ImageAnimation`（帧序列播放）
- `run: false` 可由场景逻辑控制启停
- `onSequenceChanged` 可用于触发剧情事件（如水桶装满时切换状态）

### 6.6 Inventory / ObjectStore：物品栏与持久化

#### `ObjectStore.qml`
**文件**：[`App/qml/ObjectStore.qml`](file:///workspace/App/qml/ObjectStore.qml)
- 通用键值容器：`add(obj)` / `has(obj)` / `remove(obj)` / `clear()`
- `key` / `properties` 决定哪些字段被存到 `Store.contents`
- 信号 `added` / `notAdded` / `removed` / `notRemoved` / `updated` / `cleared`

#### `Inventory.qml`
**文件**：[`App/qml/Inventory.qml`](file:///workspace/App/qml/Inventory.qml)
- 继承 `ObjectStore`
- 视觉部分：水平 `ListView`（`DelegateModel` + `ListModel` + 视觉代理 `Entity`）
- 物品放入背包时 `mover.stopped` 触发回调：移动到 `(0,660)` 位置后并入背包
- 拖出背包：`Drag.axis = XandYAxis`，落点 `DropSpot` 接收到则从 `Inventory` 移除
- `addAnimated(obj)` 开启动画模式（其它场景合成物品时常用）

### 6.7 DropSpot：拖放区
**文件**：[`App/qml/DropSpot.qml`](file:///workspace/App/qml/DropSpot.qml)
- 仅 2 行：继承 `DropArea` + `name` 属性
- 真正逻辑由各 `Object` / `Area` 内嵌的 `DropSpot` 在 `onDropped` 中实现

### 6.8 MusicPlayer / SoundBank：音频

#### `MusicPlayer.qml`
- 包装 `MediaPlayer`；`play/pause/stop` + `volume/source/muted` 别名
- 端到端媒体时通过重设 `source` 触发重放（绕过 `InvalidMedia` bug）

#### `SoundBank`
- Qak 提供；`add(tag, url)` / `play(tag, [key])` / `stop(key)`
- `core.sounds.add('object/<name>', tag, url)` 可在对象生命周期内挂载/卸载专属音效
- 全局 `SoundBank` 已在 `Core.qml` 添加：add / move / tick / tick_soft / tap / lift_motor / elevator_open / elevator_close / ding
- 关卡在 `Component.onCompleted` 中临时添加 `level<sceneName>` 命名空间，关卡销毁时自动 `clear`

### 6.9 JSONReader / Statistics / EditorOverlay：辅助工具

#### `JSONReader.qml`
- 用 `FileIO` 把 `scenes/scenes.json` 解析成 `Object`

#### `Statistics.qml`
- 通用键值统计（set/get/add/collect/reset/dump），`store: true` 时持久化到 `Store("statistics<name>")`

#### `EditorOverlay.qml`
- 调试用：按 `E` 开启，按住鼠标绘制矩形，松手后弹窗显示可粘贴到 QML 的 `Item {}` 模板
- 用于在没有 Tiled 时手动摆放对象

### 6.10 菜单与界面
| 文件 | 角色 |
|------|------|
| [`qml/menus/Main.qml`](file:///workspace/App/qml/menus/Main.qml) | 主菜单（Start / How to play / Language / About / Credits / Reset）；循环移动的 `intro.png` 背景；Reset 走 `ConfirmDialog` 二次确认 |
| [`qml/menus/Pause.qml`](file:///workspace/App/qml/menus/Pause.qml) | 暂停菜单（Resume / Menu / Exit） |
| [`qml/About.qml`](file:///workspace/App/qml/About.qml) | 版本信息 + 隐私政策（adBuild || debugBuild 时显示） |
| [`qml/Credits.qml`](file:///workspace/App/qml/Credits.qml) | 滚屏式字幕，`SequentialAnimation` 控制每段 `PauseAnimation` + `ScriptAction` 切换 |
| [`qml/ConfirmDialog.qml`](file:///workspace/App/qml/ConfirmDialog.qml) | 通用弹窗，`scale` 状态机 + 弹性动画 |
| [`qml/TextButton.qml`](file:///workspace/App/qml/TextButton.qml) | 文本按钮：双层文字（阴影+黄色描边）、`jumpOnClick` 跳跃动画、`panicClickSafety` 防误触、`bounce` 持续弹跳 |

### 6.11 场景实现（scenes/）
**基类**：[`App/qml/scenes/Base.qml`](file:///workspace/App/qml/scenes/Base.qml)
- 提供 `background`（`scenes/<name>.png`）/ `canvas`（放置所有 `Object`/`Area`/`AnimatedArea`）/ `foreground`（`scenes/<name>_fg_shadow.png`）/ `fader`（黑屏淡入）
- `Connections { target: game }` 转发 Game 全局信号到 `objectReady/objectClicked/...`
- `ready: true` 时 `fader.opacity = 0`

**关卡**：
- `0.qml` — 起点：暗室 + 电灯开关 + 漏水的水龙头 + 摇动绳子 + 出口井盖
- `1.qml` — 二层（带吊灯）
- `2.qml` — 健身房 / 电梯机械室（药瓶混色机、跑步机、发电机、画框、药柜）
- `3.qml` ~ `7.qml` — 各层楼（按场景选择电梯按钮进入）
- `8.qml` — 终局层
- `Tutorial.qml` — 9 步新手引导（使用 `currentStep` 状态机 + 4 个方向箭头）

每个关卡都有自己专属的 `Store { name: "level<n>" }`，存放本层独有的状态变量（井盖开 / 关 / 灯亮 / 水桶补丁 / 拾取状态等）。

---

## 7. 资源系统与资源打包

### 7.1 资源清单文件
| 资源 | 文件 |
|------|------|
| 所有 PNG / WAV / JSON / TTF | [`App/assets.qrc`](file:///workspace/App/assets.qrc) |
| 单独 scenes.json | [`App/json.qrc`](file:///workspace/App/json.qrc) |
| 音乐（仅 `bensound-ofeliasdream.{mp3,aac}`） | [`App/music.qrc`](file:///workspace/App/music.qrc) |
| .qm 翻译 | `App/translations.qrc` |
| QML 源 | [`App/base.qrc`](file:///workspace/App/base.qrc) |

### 7.2 assets.qrc 摘要
- **场景背景**（15 个）：`scenes/0.png` ~ `scenes/8.png`、`6office.png`、暗幕 `0_darkness.png`、`2_darkness_overlay_{left,right}.png` 及对应 `_fg_shadow.png`
- **特殊道具面板**：`elevator_panel`、`flask_mixer`、`keypad`、`lift_panel`、`medicine_cabinet`、`whiteboard`
- **音效**：~50 个 `.wav`，覆盖按钮 / 拾取 / 电梯 / 漏水 / 僵尸 / 枪声 / 砸玻璃
- **精灵**：按主题分类（瓶、桶、按钮、电缆、注射器、电表、电池、保险丝、玻璃罩、谷粒、锤子、仓鼠、绳索、活鼠、水、僵尸、玩具、梯子、画、爆米花机等），多数为序列帧

### 7.3 加载方式
- 启动时 `rcc -binary` 生成 `assets.rcc`
- `QResource::registerResource(assetPath)` 挂到 `qrc:///`
- QML 中通过 `App.getAsset("sprites/.../0001.png")` 获得运行时路径，再赋给 `Image.source`

---

## 8. 本地化（i18n）

### 8.1 支持语言
- `en`（默认，无 .qm）
- `es`（西班牙）
- `da`（丹麦）
- `nl`（荷兰）
- `.ts` / `.qm` 存在但代码未完整接入：`ru`（俄）

### 8.2 翻译文件
- [`App/translations/DeadAscend.ts`](file:///workspace/App/translations/DeadAscend.ts)（源语言/模板）
- `App/translations/DeadAscend_{en,es,da,nl}.ts/.qm`
- [`App/translations/Extra.qml`](file:///workspace/App/translations/Extra.qml)：由 [`sbin/translation.py`](file:///workspace/sbin/translation.py) 从 `scenes/scenes.json` 抽取所有 `description` 生成，挂在 `fromEditor` 翻译上下文上

### 8.3 翻译工作流（[docs/Translations.md](file:///workspace/docs/Translations.md)）
```bash
# 1. 抽取 scenes.json 描述 → Extra.qml
python ./sbin/translation.py ./App/assets/scenes/scenes.json
mv ./Extra.qml ./App/translations/

# 2. 更新 .ts
cd App && lupdate App.pro -ts translations/*.ts

# 3. 翻译者用 Qt Linguist
linguist translations/DeadAscend_*.ts

# 4. 发布 .qm
lrelease translations/*.ts
```

### 8.4 运行时切换
- 主菜单 Language 按钮（`menus/Main.qml`）依序循环 `en → es → da → nl → en`
- 切换后 `App.language = "..."` → `App.qml` 调用 `languageSwitcher.selectLanguage(language)` 重新加载 .qm
- `App.lst`（绑到 `languageSwitcher.switched`）作为 `Q_PROPERTY changed` 信号源，使所有 `text: App.lst + qsTr("...")` 自动重绘

---

## 9. 数据驱动：Tiled 地图 + scenes.json

### 9.1 工作流
1. 用 [Tiled](https://www.mapeditor.org/) 编辑 [`scenes/scenes.tmx`](file:///workspace/scenes/scenes.tmx)
2. 导出为 [`App/assets/scenes/scenes.json`](file:///workspace/App/assets/scenes/scenes.json)
3. `Game.qml.loadScene()` 在运行时解析

### 9.2 JSON 结构（简化）
```json
{
  "layers": [
    {
      "type": "objectgroup",
      "name": "0",                        // 关联到 scene 名
      "objects": [
        {
          "name": "rope_dangle",
          "type": "Area",                  // Area / Object
          "x": 494, "y": 107, "width": 65, "height": 191,
          "properties": {
            "description": "...",
            "stateless": true,
            "keys": ["bucket","bucket_patched"]
          },
          "tileId": 12
        }
      ]
    }
  ],
  "tilesets": [
    {
      "name": "0",
      "tiles": { "12": { "image": "../sprites/rope/dangle/0001.png" } }
    }
  ]
}
```

### 9.3 字段映射
| JSON 字段 | QML 端用法 |
|-----------|------------|
| `name` | Game 查找对象 (`getObject` / `blacklistObject` / `spawnObject`) 的主键 |
| `type` | `"Area"` / `"Object"` 决定孵化哪个 `Component` |
| `properties` | 被 `Aid.extend(object, object.properties)` 拍平 |
| `tileId` | 通过 `tiles[tileId].image` 解析 `itemSource`（注意 Tiled y 是左下原点，代码已 `y -= height` 校正） |
| `combines`（JSON 字符串） | 解析为 `keys` 数组，用于 `DropSpot` 匹配 |
| `sounds`（对象或 JSON 字符串） | 自动通过 `App.getAsset` 解析每个路径 |
| `soundMap` | 动作 → 音效 tag 的映射 |
| `description` | 单字符串或 `[ "a", "b" ]` 数组，会按阅读速度自动翻页 |

---

## 10. 键盘 / 调试快捷键
注册位置：[`App/qml/Core.qml` 的 `FocusScope.Keys.onReleased`](file:///workspace/App/qml/Core.qml#L388-L427)

| 键 | 行为 |
|----|------|
| `E` | 切换 `EditorOverlay`（绘制矩形生成 QML Item 模板） |
| `A` | 切换 `Qak.doDebug`（Qak 内部调试输出） |
| `Esc` / `Q` | `modes.set('quit')` |
| `Back` / `Backspace` | 弹 `goBack()` 栈 |
| `F` | 切换屏幕模式（窗口/全屏） |
| `G` | 切换 `view.viewport.fillMode` |
| `D` | `App.dbg = !App.dbg`（启用日志） |
| `S`（仅 `App.dbg`） | 直接进入 `game` 模式 |
| `P` | `pauses.user` 切换（暂停） |
| `M` | 静音/取消背景乐 |
| `N` | 静音/取消音效 |

---

## 11. 平台集成（Android / iOS / macOS）

### 11.1 Android
- [`App/platforms/android/`](file:///workspace/App/platforms/android/)：gradle 工程壳
- `AndroidManifest.xml` / `build.gradle` / `gradlew*`
- 资源：`res/drawable*/icon.png`、`splash_image.png`、`splash.xml`
- 必须在 Firebase console 部署自己的 `google-services.json`（`App.pro` 留了 `TODO` 注释）
- `assets.rcc` 通过 `assets.pri` 复制到 `android/assets/`

### 11.2 iOS
- [`App/platforms/ios/`](file:///workspace/App/platforms/ios/)：`Info.plist`、各种 `AppIcon*` 图标、`iTunesArtwork`、`LauncherScreen.xib`、`splash_image.png`
- 需要自带 `GoogleService-Info.plist`（`App.pro` 中 `DISTFILES` 留有占位）
- 音乐 `.aac` 通过 `QMAKE_BUNDLE_DATA` 复制到 app 沙箱根目录（解决 iOS MediaPlayer 无法从 .rcc 加载 .aac 的问题）
- `deployment.pri` 在 macos/ios 下把 `assets.rcc` 装入 `.app/Contents/Resources/`

### 11.3 macOS
- [`App/platforms/macos/Info.plist.in`](file:///workspace/App/platforms/macos/Info.plist.in)
- `app.icns` 由 `gfx/icon.svg` 生成
- 注意 `QMAKE_BUNDLE` 由 qmake 在 macos 下自动设置

### 11.4 桌面部署
- `qmake -r "BIN_DIR=/usr/bin" "ASSETS_DIR=/usr/share/deadascend"`
- `make install` 把可执行文件放到 `BIN_DIR`，把 `assets.rcc` 放到 `ASSETS_DIR`
- `make uninstall` 暂未提供（需手动 rm）

---

## 12. 常见扩展点

### 12.1 添加新关卡
1. 在 Tiled 中编辑 `scenes.tmx`，新增一个 `objectgroup`（`name="9"`）并放置对象
2. 导出为 `scenes/scenes.json`，同步 `App/assets/scenes/scenes.json`
3. 新建 `App/qml/scenes/9.qml`（继承 `Base.qml`，实现关卡内容）
4. 在 [`App/base.qrc`](file:///workspace/App/base.qrc#L29-L33) 添加该文件
5. 资源（如新增 `9.png`/`9_fg_shadow.png`）追加到 `App/assets.qrc`
6. 通过 `goToScene("9")` 触发

### 12.2 添加新物品
1. 把 PNG 资源放进 `App/assets/sprites/<theme>/<name>.png` + `<name>_icon.png`
2. 追加到 `App/assets.qrc`
3. 在 Tiled 的对应关卡放置 `Object`，name 设为 `<name>`，tileId 指向该图
4. 在 `Game.qml` `objectComponent`（`Object.qml`）即可拾取使用

### 12.3 添加新的全局组合
在 `App/qml/Game.qml` 的 `onObjectCombined` 处理器中追加：
```qml
onObjectCombined: {
    if(object.name === "x" && otherObject.name === "y") {
        combineXandY(object, otherObject)
    }
}
```
参考已有的 `combineBucketWithGum`（[Game.qml:1217-1251](file:///workspace/App/qml/Game.qml#L1217-L1251)）。

### 12.4 添加新的模式
在 `App/qml/Core.qml` 的 `Modes { id: modes }` 中追加：
```qml
Mode {
    name: 'howto'
    onEnter: howtoLoader.opacity = 1
    onLeave: howtoLoader.opacity = 0
}
```
并加一个 `Loader { id: howtoLoader; source: 'HowTo.qml' }` 到 `view`。

### 12.5 添加新的语言
1. 在 `App/translations/` 复制一份 `DeadAscend_en.ts` → `DeadAscend_<lang>.ts`
2. `lupdate` + 翻译 + `lrelease`
3. 在 `App.pro` 的 `TRANSLATIONS` 列表追加
4. 在 `App/qml/menus/Main.qml` 顶部按钮循环和国旗 `Grid` 中追加分支
5. 在 `App/src/languageswitcher.cpp::selectLanguage` 追加分支调用 `load("DeadAscend_<lang>")`
6. 在 `App/qml/App.qml` 的 `language` 路径中也需相应处理

### 12.6 替换 / 增加 C++ 类型
1. 在 `App/src/` 添加 `.h` / `.cpp`
2. `App.pro` 的 `SOURCES` / `HEADERS` 中加入
3. `App/main.cpp` 中 `qmlRegisterType<...>` 注册
4. 在 QML 中 `import <Module> 1.0` 使用

---

## 附：关键 QML 信号流

```
用户点击 → Object.onClicked
        → Object.addToInventory() (若 autoInventory)
        → Object.play('onClicked')
        → game.objectClicked(object)
            → Base.qml.Connections.onObjectClicked
                → 场景内 onObjectClicked 处理
                → App.event.pub('game/object/clicked', ...)
                    → Analytics 上报到 Firebase

用户拖动物品 → Object.onDragStarted
        → at = "dragged" / z = 100
        → game.objectDragged(object)

用户在 DropSpot 松手
        → DropSpot.onDropped
        → game.objectCombined(host, drag.source) (通常是物品被拖到另一物品上时)
        → onObjectCombined: 业务逻辑（例如 combineBucketWithGum）
        → blacklist + spawnObject 新物品
        → game.setText("...")
```

---

## 附：版本与构建宏

| 宏 | 来源 | 用途 |
|----|------|------|
| `VERSION` | `App.pro` 中 `VERSION=1.1.3` | 应用版本号 |
| `GIT_VERSION` | [`gitversion.pri`](file:///workspace/gitversion.pri) 解析 | git describe 输出 |
| `QAK_VERSION` / `QAK_GIT_VERSION` | Qak 提供 | Qak 版本 |
| `QTFIREBASE_VERSION` / `QTFIREBASE_GIT_VERSION` | QtFirebase 提供 | QtFirebase 版本 |
| `ASSETS_DIR` | `qmake` 传参 | 安装路径 |
| `QTFIREBASE_BUILD_ADMOB` | QtFirebase | 决定 `adBuild` |
| `QT_DEBUG` | Qt | 决定 `debugBuild` |
| `VERSION` (QML 上下文) | `main.cpp` `setContextProperty` | 在 `About.qml` 中显示 |

---

> **文档约定**：
> - 本文档基于 `App.pro` 的 `VERSION = 1.1.3`、`gitversion.pri` 与代码扫描得出。
> - 所有代码引用使用 `file:///` 协议以便在 IDE 中点击跳转。
> - 若需追溯运行时数据流，请优先阅读 [`App/qml/Game.qml`](file:///workspace/App/qml/Game.qml) 与 [`App/qml/scenes/0.qml`](file:///workspace/App/qml/scenes/0.qml)（最具代表性的两个文件）。
