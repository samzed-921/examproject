# 迷雾档案 —— 校园线索推理与多结局探索 App

> 《鸿蒙高级应用开发工程师认证》期末大作业 · 选题主题一
> HarmonyOS 5.0.5(17) · ArkTS · ArkUI · Preferences · Hypium · 独立完成（GitHub：[@samzed-921](https://github.com/samzed-921)）

校园推理探索类 HarmonyOS 应用：校庆前夜，校史馆镇馆之宝「星轨怀表」在闭馆后的档案室中不翼而飞。玩家扮演校园调查员，在 **4 个可探索场景**、**18 个事件节点** 中翻查记录、与人对话、做出有真实后果的选择，收集 **9 条线索**，在 **线索板** 上验证 **3 条推理**，最后在 **终审** 中判断嫌疑人、作案手法与怀表去向，进入 3 种不同结局之一。核心业务数据通过 Preferences 持久化，强杀进程后重新打开可恢复进度。

---

## 安装包（release/）

最新构建的 HarmonyOS 安装包（HAP）保存在项目目录中：

- **文件**：[release/MistyFiles-20230313122-v1.0.0.hap](release/MistyFiles-20230313122-v1.0.0.hap)
- **应用**：迷雾档案（包名 `com.example.examproject`，入口 `EntryAbility`，版本 1.0.0，约 0.7 MB）
- **已验证**：HarmonyOS 5.0.5(17) 模拟器上 `hdc install -r` 安装成功并正常启动

安装（模拟器已在线）：

```bash
HDC="/e/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe"
"$HDC" list targets                       # 应显示 127.0.0.1:5555
"$HDC" install -r "release/MistyFiles-20230313122-v1.0.0.hap"
"$HDC" shell aa start -a EntryAbility -b com.example.examproject
```

Windows 下也可直接双击 [`release/install_hap.bat`](release/install_hap.bat) 自动安装并启动；详细说明与校验信息见 [`release/安装说明.txt`](release/安装说明.txt)。该 HAP 为未签名调试包，可直接安装到本机模拟器；安装到真机需在 DevEco Studio 中配置自动签名后重新构建。

---

## 功能特性

| 模块 | 说明 |
| --- | --- |
| 接案与委托书 | 首页「开始调查」→ 委托书阅读 →「接受调查 · 签下名字」进入勘查阶段；自动存档 |
| 4 个可探索场景 | 校史馆大厅、旧报刊阅览室、档案室（向林老师申请门禁或未警觉时由周明远开门解锁）、钟楼旧广播室（取得 C-05 后解锁） |
| 18 个事件节点 / 28 个可选行动 | 调查、对话、风险选择四类行动；一次性选项执行后隐藏，前置线索/标志不足时置灰并提示原因 |
| 9 条可查阅线索 | C-01 借阅登记残页、C-02 后窗窗栓、C-03 摄影社取景条、C-04 监控盲区草图、C-05 钟楼钥匙借用条、C-06 文学社截稿单、C-07 钟表行估价单、C-08 林老师值班记录、C-09 星轨怀表 |
| 线索与选择真实影响后续 | 惊动周明远 → C-01、C-07 永久消失、周明远拒绝带路；对陈屿施压 → C-03 永久不可得；无端质问苏晚晴 → 影响错误指认附记；向林老师通气 → 真相结局附记变化；部分节点需要前置线索（C-04）或前置对话才能继续 |
| 线索板 | 9 格线索卡：已归档可展开详情、未归档显示「未发现线索」；归档进度条与计数实时更新 |
| 推理验证 | D1 手法（C-01+C-02+C-04+C-08）、D2 动机（C-03+C-06+C-07）、D3 去向（C-05+C-09）；集齐线索后主动提交验证，输出结论并推动阶段进入「推理」 |
| 终审与 3 个结局 | 准入：已接案 + ≥4 条线索 + ≥1 条推理验证；按嫌疑人/手法/去向与已完成推理、线索完整度判定 `truth` / `mist` / `wrong` |
| 阶段进度与关键状态 | 顶部五阶段进度条（接案→勘查→推理→终审→结局）与状态条：线索 x/9、推理 x/3、档案室解锁状态、钟楼解锁状态、周明远是否警觉，以及条件显示的陈屿/林老师状态 |
| 存档与重开 | 每次行动自动保存到 Preferences（`misty_files_auto_save`）；3 个手动存档位（`misty_files_slot_1..3`）可存入/读取/删除；重开需确认并覆盖自动存档、不删除手动槽位 |
| 进程结束恢复 | 启动时从 Preferences 读取并校验自动存档，首页显示「继续调查 · 阶段 · 线索 x/9 · 推理 x/3」，点击后恢复阶段、场景、线索与节点状态 |
| 视觉与动画 | 深色「档案 noir」风格；徽章呼吸动画、进度条宽度动画、结局文案淡入上移、事件底部面板、确认弹窗与 Toast 反馈 |

### 三个结局及触发条件

| 结局 | 触发条件（`GameEngine.submitJudgment` 按优先级判定） |
| --- | --- |
| 结局 1 · 真相大白 `truth` | 嫌疑人 = 周明远，手法 = 用代管的备用钥匙进入、再从后窗离开并伪造入侵，去向 = 钟楼旧广播室，且已验证 3/3 条推理、收集 9/9 条线索 |
| 结局 2 · 迷雾未散 `mist` | 嫌疑人 = 周明远，但推理未完成（<3）、关键线索缺失、手法判断错误或去向判断错误 |
| 结局 3 · 错位的指控 `wrong` | 嫌疑人 ≠ 周明远（苏晚晴 / 陈屿 / 林老师） |

> 完整剧情、数据模型、接口契约、边界与验收标准见 [docs/软件需求说明书.md](docs/软件需求说明书.md)。

---

## 界面截图

| 首页 | 委托书 | 现场勘查 |
| --- | --- | --- |
| ![首页](docs/screenshots/01-home.jpeg) | ![委托书](docs/screenshots/02-intro.jpeg) | ![现场](docs/screenshots/03-scene-hall.jpeg) |
| **事件结算 · 获得线索** | **线索板 9/9** | **推理验证 3/3** |
| ![事件](docs/screenshots/04-event-clue.jpeg) | ![线索板](docs/screenshots/07-clue-board.jpeg) | ![推理验证](docs/screenshots/10-deduce-verified.jpeg) |
| **终审表单** | **提交确认** | **真相大白结局** |
| ![终审](docs/screenshots/11-judge-selected.jpeg) | ![确认](docs/screenshots/12-judge-confirm.jpeg) | ![结局](docs/screenshots/13-ending-truth.jpeg) |
| **迷雾未散结局** | **错位的指控结局** | **进程重启后恢复** |
| ![迷雾未散](docs/screenshots/18-ending-mist.jpeg) | ![错位指控](docs/screenshots/19-ending-wrong.jpeg) | ![恢复](docs/screenshots/16-restore-home.jpeg) |

更多截图（阅览室、钟楼、线索详情、推理初始、存档弹窗、强杀恢复等）位于 [`docs/screenshots/`](docs/screenshots/)。

**真实录屏**：[docs/demo.mp4](docs/demo.mp4)（在 HarmonyOS 5.0.5 模拟器上由 `scripts/playthrough.py` 驱动完成接案 → 场景探索 → 9 条线索 → 线索板 → 3 条推理验证，使用设备端 `snapshot_display` 逐帧采集真实屏幕后降采样合成；视频末尾附终审选择、提交确认与「真相大白」结局的关键画面，均为同一轮模拟器真实运行截图）。

---

## 开发与运行环境

| 项目 | 版本 / 说明 |
| --- | --- |
| DevEco Studio | 5.0.5（`E:\DevEco Studio`） |
| HarmonyOS SDK | 5.0.5(17) / API 17（`E:\DevEco Studio\sdk`，`compatibleSdkVersion` 与 `targetSdkVersion` 均为 5.0.5(17)） |
| 语言与框架 | ArkTS（严格模式）、ArkUI（Stage 模型，状态管理 V1） |
| 构建工具 | hvigor 5.17.6（`E:\DevEco Studio\tools\hvigor\bin\hvigorw.js`），DevEco 自带 Node.js 18.20.1 与 JBR |
| 持久化 | `@kit.ArkData` Preferences（实例 `misty_files_store`） |
| 测试 | `@ohos/hypium 1.0.21` 本地单元测试 25 条；`uitest` 模拟器 UI 自动化脚本 |
| 模拟器 | Huawei_Phone（x86，1260×2720，HarmonyOS 5.0.5(17)），本地路径 `E:\huawei\Huawei_Phone`，启动后 `hdc list targets` 看到 `127.0.0.1:5555` |
| 应用包名 / Ability | `com.example.examproject` / `EntryAbility` |

### 方式一：DevEco Studio 运行（推荐）

1. 打开 DevEco Studio 5.0.5，选择 **Open**，打开本目录 `E:\devecostudioprojects\examproject`，等待工程同步完成。
2. 在 Device Manager 中启动本地模拟器 `Huawei_Phone`（镜像位于 `E:\huawei\Huawei_Phone`）。
3. 顶部运行配置选择模块 `entry` 与已启动的模拟器，点击 **Run**。应用安装后会自动启动首页。

### 方式二：命令行构建、安装与启动（Git Bash 示例）

```bash
export JAVA_HOME="E:/DevEco Studio/jbr"
export DEVECO_SDK_HOME="E:/DevEco Studio/sdk"
export PATH="/e/DevEco Studio/jbr/bin:/e/DevEco Studio/tools/node:/e/DevEco Studio/tools/ohpm/bin:$PATH"

# 1) 构建 debug HAP
node "/e/DevEco Studio/tools/hvigor/bin/hvigorw.js" assembleHap \
  --mode module -p product=default -p module=entry@default -p buildMode=debug --no-daemon
# 产物：entry/build/default/outputs/default/entry-default-unsigned.hap

# 2) 安装到已启动的模拟器并启动
HDC="/e/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe"
"$HDC" list targets                       # 应显示 127.0.0.1:5555
"$HDC" install -r entry/build/default/outputs/default/entry-default-unsigned.hap
"$HDC" shell aa start -a EntryAbility -b com.example.examproject
```

> 说明：工程未配置 `signingConfigs`，构建得到的是未签名 HAP；本机 HarmonyOS 5.0.5 模拟器已验证可直接安装运行。若要安装到真机，请在 DevEco Studio 中为工程配置自动签名后重新构建。

---

## 自动化测试

### 1. 本地单元测试（Hypium，25 条）

```bash
export JAVA_HOME="E:/DevEco Studio/jbr"
export DEVECO_SDK_HOME="E:/DevEco Studio/sdk"
export PATH="/e/DevEco Studio/jbr/bin:/e/DevEco Studio/tools/node:/e/DevEco Studio/tools/ohpm/bin:$PATH"
node "/e/DevEco Studio/tools/hvigor/bin/hvigorw.js" test \
  --mode module -p module=entry@default -p product=default --no-daemon
```

结果写入 `entry/.test/default/intermediates/test/coverage_data/test_result.txt`（仓库内副本：[docs/test-result.txt](docs/test-result.txt)）：

```text
Tests run: 25, Failure: 0, Error: 0, Pass: 25, Ignore: 0
```

- 用例文件：`entry/src/test/GameEngine.test.ets`（18 条）与 `entry/src/test/SaveManager.test.ets`（7 条），入口 `entry/src/test/List.test.ets`。
- 覆盖统计：**正常 16 条 / 边界 6 条 / 异常 3 条**，满足「至少 6 条、覆盖正常、边界与异常」的要求。
- Mock 设计：业务引擎为纯函数、无设备依赖；`SaveManager` 依赖 `KeyValueStore` 接口，测试用 `FakeStore` 模拟正常读写、损坏 JSON 以及 `get/set/remove` 抛错。
- 覆盖内容：完整真结局路径、三种结局条件、惊动周明远 / 拒绝陈屿等不可逆分支、终审门槛临界值（恰好 4 线索 + 1 推理）、重复操作、非法输入、序列化/反序列化损坏数据、存档槽位越界与损坏、存储异常降级等。

### 2. 模拟器 UI 自动化回归与录屏

依赖 Python 3 与 `opencv-python`（`scripts/playthrough.py` 用于合成 MP4）。模拟器在线且应用位于委托书页面（可通过「存档 → 重新开始调查 → 确认重开」回到委托书）：

```bash
# 单个操作示例
python scripts/ui_auto.py texts                      # 查看当前页面文本与坐标
python scripts/ui_auto.py tap-text "开始调查"         # 点击包含该文本的节点
python scripts/ui_auto.py shot docs/screenshots/x.jpeg

# 完整真结局通关 + 关键页面截图 + 录屏（约数分钟，取决于模拟器性能）
python scripts/playthrough.py
```

脚本通过 `hdc shell uitest dumpLayout` 定位文本、`uitest uiInput click/swipe` 执行点击与滚动，并在设备端循环执行 `snapshot_display` 采集真实屏幕帧，结束后拉取并合成 `docs/demo.mp4`。

### 3. 持久化恢复验证

1. 进行一次调查（例如接受委托并取得值班记录 C-08 与借阅登记残页 C-01）；
2. 执行 `hdc shell aa force-stop com.example.examproject` 强制结束进程；
3. 重新执行 `hdc shell aa start -a EntryAbility -b com.example.examproject`；
4. 首页出现「继续调查 · 勘查 · 线索 2/9 · 推理 0/3」及「上次自动存档」摘要（`docs/screenshots/16-restore-home.jpeg`），点击继续后恢复原场景、阶段、线索与节点状态（`docs/screenshots/17-resume-after-restart.jpeg`）。

存档管理弹窗（自动存档状态、三个手动存档位存入/读取/删除）见 `docs/screenshots/15-save-dialog.jpeg`。

---

## 系统架构

![系统架构图](docs/images/architecture.png)

- **表现层**：`pages/Index.ets` 根页面负责启动加载、屏幕路由与 `@Watch` 自动存档；`view/HomeView.ets`、`view/GameView.ets`、`view/EndingView.ets` 负责页面展示与交互；`common/Theme.ets` 统一主题色。
- **业务逻辑层**：`service/GameEngine.ets` 为纯 ArkTS 业务引擎（无 `@kit` 依赖），实现阶段状态机、选项校验与结算、风险分支、推理验证、终审准入、结局判定以及序列化校验；可在主机环境直接运行单元测试。
- **数据层**：`model/GameTypes.ets` 定义类型契约；`data/StoryData.ets` 维护全部剧情与规则数据；`service/SaveManager.ets` 在 `KeyValueStore` 抽象上实现自动/手动存档与异常兜底；`service/PreferencesStore.ets` 适配 `@kit.ArkData` Preferences。

业务流程图见 [docs/images/flow.png](docs/images/flow.png)，模块与接口详细设计见 [docs/软件需求说明书.md](docs/软件需求说明书.md)。

### 持久化键规划

| 键 | 内容 |
| --- | --- |
| `misty_files_auto_save` | 当前调查完整 `GameState` JSON（每次状态变化后 `set` + `flush`） |
| `misty_files_slot_1` ~ `misty_files_slot_3` | 三个手动存档位，内容格式相同 |

读取时 `deserializeState` 校验阶段、必要数组字段、未知/重复 ID，并对结局阶段非法结局 ID 回退为 `mist`；损坏槽位显示「存档损坏，建议删除」，存储读写失败返回 `false/null` 并在界面提示，不导致崩溃。选择 Preferences 的原因是单局状态仅约 1 KB 且为键值形态；其 XML 模式不适合多进程并发与大规模数据，后续如需多周目检索可经 `KeyValueStore` 抽象迁移到 RDB。

---

## 目录结构

```text
examproject/
├── AppScope/                              应用配置与图标
├── entry/src/main/
│   ├── ets/
│   │   ├── common/Theme.ets               深色档案主题常量
│   │   ├── data/StoryData.ets             场景、节点、选项、线索、推理、结局数据
│   │   ├── model/GameTypes.ets            类型、枚举与数据结构
│   │   ├── service/GameEngine.ets         纯业务引擎（可单测）
│   │   ├── service/SaveManager.ets        存档管理（KeyValueStore 抽象）
│   │   ├── service/PreferencesStore.ets   Preferences 适配器
│   │   ├── view/HomeView.ets              首页
│   │   ├── view/GameView.ets              调查主界面
│   │   ├── view/EndingView.ets            结局页
│   │   ├── pages/Index.ets                根页面：路由、自动存档、回调
│   │   ├── entryability/EntryAbility.ets  入口 Ability（含系统栏配色）
│   │   └── ...
│   └── resources/                         字符串、颜色、媒体资源
├── entry/src/test/                        Hypium 本地单元测试（25 条）
├── entry/src/ohosTest/                    设备侧测试脚手架
├── scripts/
│   ├── ui_auto.py                         hdc/uitest UI 自动化辅助
│   ├── playthrough.py                     完整真结局回归 + 截图 + 录屏
│   ├── persistence_check.py               强杀进程后重启恢复验证 + 截图
│   ├── endings_demo.py                    从手动存档复现迷雾/错位指控结局 + 截图
│   ├── make_diagrams.py                   生成架构图与业务流程图
│   └── make_report.py                     生成个人报告 docx（自动读取 git log）
├── docs/
│   ├── 软件需求说明书.md
│   ├── test-result.txt                    单元测试实际输出
│   ├── demo.mp4                           真实屏幕帧合成的演示视频
│   ├── images/architecture.png、flow.png
│   └── screenshots/                       真机/模拟器运行截图
├── release/
│   ├── MistyFiles-20230313122-v1.0.0.hap  可安装 HAP 安装包（约 0.7 MB）
│   ├── install_hap.bat                    Windows 一键安装并启动脚本
│   └── 安装说明.txt                       安装包信息、校验值与安装/卸载步骤
├── 鸿蒙高级应用开发工程师认证-20230313122-杨宇程-期末大作业报告.docx
├── build-profile.json5 / oh-package.json5 / hvigorfile.ts / hvigor/
└── README.md
```

---

## 交付文档

| 文档 | 路径 |
| --- | --- |
| 软件需求说明书 | [docs/软件需求说明书.md](docs/软件需求说明书.md) |
| 期末大作业个人报告（Word） | [鸿蒙高级应用开发工程师认证-20230313122-杨宇程-期末大作业报告.docx](鸿蒙高级应用开发工程师认证-20230313122-杨宇程-期末大作业报告.docx)（20230313122 · 杨宇程 · 23物联1） |
| 系统架构图 / 业务流程图 | [docs/images/architecture.png](docs/images/architecture.png)、[docs/images/flow.png](docs/images/flow.png) |
| 单元测试结果 | [docs/test-result.txt](docs/test-result.txt) |
| 演示录屏 | [docs/demo.mp4](docs/demo.mp4) |
| 安装包（HAP） | [release/MistyFiles-20230313122-v1.0.0.hap](release/MistyFiles-20230313122-v1.0.0.hap) |
| 运行截图 | [docs/screenshots/](docs/screenshots/) |

> 报告由 `scripts/make_report.py` 根据本仓库真实 `git log`、实际测试结果与截图生成；本版本对应 `STUDENT_NAME=杨宇程 STUDENT_ID=20230313122 CLASS_NAME=23物联1 python scripts/make_report.py`，如需修改封面信息可重新执行脚本。

---

## 已知限制与后续计划

- 当前为单机离线、单案件体验；未包含云存档、多语言、音效（不属于选题要求）。
- Preferences 适合小体量键值数据；若后续扩展多章节、多周目记录检索与统计，计划迁移到 RelationalStore（RDB），并通过 `KeyValueStore` 抽象保持引擎与 UI 不变。
- 当前基于 ArkUI 状态管理 V1；后续计划学习 V2（`@ObservedV2`/`@Trace`、`@Local`/`@Param`、`@Monitor`）并在保持现有测试与 UI 回归通过的前提下评估迁移。

## 参考资料

- 华为开发者联盟：通过用户首选项实现数据持久化 (ArkTS)，<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/data-persistence-by-preferences>
- 华为开发者联盟：@ohos.data.preferences (用户首选项) API 参考，<https://developer.huawei.com/consumer/cn/doc/HarmonyOS-references/js-apis-data-preferences>
- 华为开发者联盟：状态管理概述，<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-state-management-overview>
- 华为开发者联盟：@Builder 装饰器：自定义构建函数，<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-builder>
- 华为开发者联盟：@Builder 装饰器参数传递限制与使用方式介绍，<https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/faqs-arkui-1078>
- 华为开发者联盟：单元测试框架使用指导，<https://developer.huawei.com/consumer/cn/doc/doccenter-testing/unittest-guidelines>
- 本地 SDK 声明：`E:/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.data.preferences.d.ts`、`component/common.d.ts`（访问/核对日期：2026-12-25）

---

**独立完成声明**：本项目由 GitHub 账号 [`samzed-921`](https://github.com/samzed-921) 独立完成全部设计、编码、测试、文档与交付；仓库所有提交均由该账号完成。
