# MarkdownKit 完整需求与设计规格

> 文档状态：需求与架构基线
>
> 目标：定义一个与 `design-kit` 同级、完全原生 Qt Quick 的 Markdown 文档编辑内核。本文是后续实现、评审、测试和验收的唯一基线；代码未实现的内容不能在产品说明中宣称已完成。

---

## 1. 项目定位

MarkdownKit 不是文件管理器，也不是章节管理器，更不是 Moyu 业务层。它是一套可嵌入其他 Qt/QML 应用的文档组件库，负责：

- Markdown 文档内核。
- 原生富文本实时所见即所得编辑。
- Markdown 结构解析与自定义结构规则。
- 自定义区段、场景、节拍等语义节点。
- 文内批注、批注时间线和批注显示布局。
- 修订候选与差异显示。
- 流式 Markdown 预览与流式修订候选。
- 文档位置映射、编辑事务和撤销重做。
- QML 渲染与交互组件。

MarkdownKit 不负责：

- 文件打开、保存、另存为。
- SQLite 或其他数据库读写。
- 自动保存策略。
- 项目、章节、人物、场景等业务实体。
- AI 请求、模型连接和网络通信。
- 账号、权限、同步和多人协作。
- 侧边栏、工作台、属性检查器等应用布局。
- WebEngine、浏览器 DOM、HTML 编辑器。

宿主应用通过公开 API 注入正文、批注快照、规则、流式片段和业务回调，并接收 Markdown 编辑事务、批注变化和修订操作。

---

## 2. 必须遵守的产品原则

### 2.1 一个编辑表面，不拆成三种编辑器模式

MarkdownKit 的核心编辑器只有一个：

> 原生富文本实时所见即所得编辑器。

不把“写作模式、源码模式、阅读模式”设计成 MarkdownEditor 的三种用户模式。它们会导致用户在不同编辑器之间切换、光标丢失、选区丢失、撤销栈割裂，也违背 Typora 式连续编辑体验。

核心编辑器默认：

- 可直接输入。
- Markdown 语法以视觉格式显示。
- 语法标记按光标上下文智能隐藏或显现。
- Markdown 原文作为底层持久化内容。
- 用户不需要理解内部 Markdown 源码才能编辑。

如果宿主确实需要查看原始 Markdown，应使用独立的 `MarkdownSourceEditor` 组件或宿主自己的源码查看页面；它不是 `MarkdownEditor` 的模式切换。

### 2.2 Markdown 原文是正文真相

Markdown 原文是唯一正文真相。富文本投影、AST、节点索引、批注装饰、修订显示和流式候选都是派生数据。

禁止：

- 每次输入都用 `QTextDocument::toMarkdown()` 覆盖整个正文。
- 把 HTML 作为正文中间格式。
- 重新序列化时静默丢失未知 Markdown 语法。
- 把批注、修订或流式候选直接写进正文。

编辑应尽量转换成局部 `[start, end)` 源码替换事务，未被修改的源码切片保持不变。

### 2.3 所有编辑都是事务

键盘输入、粘贴、格式化按钮、列表转换、引用转换、查找替换、修订接受、自定义节点操作都必须进入统一编辑事务。

每个事务应包含：

- 文档 ID。
- 基准 revision。
- 源码替换列表。
- 操作来源。
- 选区前状态。
- 选区后状态。
- 受影响的节点。
- 受影响的批注锚点。
- 是否可撤销。

一次用户操作对应一次撤销记录。批注显示、主题切换和候选流式追加不应进入正文撤销栈。

### 2.4 不依赖 WebEngine

MarkdownKit 必须使用 Qt Quick、QTextDocument、QTextCursor、QQuickTextDocument、QML Item、Loader、ListView 等原生能力实现。

不允许依赖：

- Qt WebEngine。
- CodeMirror。
- ProseMirror。
- 浏览器 DOM。
- HTML iframe。
- 外部浏览器进程。

---

## 3. 用户体验要求

## 3.1 Typora 式实时富文本编辑

用户输入：

```markdown
# 第一章

这是 **重要内容**。
```

编辑器视觉上应显示：

- “第一章”作为标题排版。
- “重要内容”以粗体显示。
- 光标进入粗体范围时，可以显示 `**` 标记或提供可见的格式上下文。
- 光标离开后，`**` 默认隐藏。

必须支持以下行为：

- 标题、粗体、斜体、删除线、行内代码、链接、引用、列表、任务列表、代码块、表格等基础 Markdown 结构的可视化编辑。
- 输入 `# ` 后形成标题。
- 输入 `> ` 后形成引用。
- 输入 `- ` 后形成无序列表。
- 输入 `1. ` 后形成有序列表。
- 输入 `- [ ] ` 后形成任务项。
- 回车后列表延续。
- 空列表项再次回车退出列表。
- Backspace 在结构边界处取消格式或合并段落。
- Ctrl+B、Ctrl+I、Ctrl+Shift+S 等格式命令可撤销。
- 复制只复制正文，不复制批注和修订装饰。
- 粘贴内容经过可控清洗，不能静默丢失 Markdown。

### 3.1.1 输入法要求

中文输入法预编辑期间：

- 不重建当前编辑器。
- 不移动光标。
- 不抢回车、空格和方向键。
- 不在拼音未提交时触发 Markdown 结构转换。
- 不因批注、修订或流式刷新打断组词。

### 3.1.2 光标与选区要求

- 视觉位置和源码位置双向映射。
- 统一使用 UTF-16 处理 QML/TextEdit 位置。
- 与宿主交换时支持 UTF-8 字节范围。
- 不能把代理对、组合字符或 Emoji 切成半个字符。
- 跨段选择必须可复制、删除、替换和撤销。
- 切换宿主页面后，DocumentSession 可恢复光标和选区。

---

## 4. 自定义语法与语义结构

自定义符号不是简单的颜色替换，而是用于声明文档结构。

### 4.1 场景区段示例

```markdown
# 第七章 江湖夜雨

%% 客栈

沈秋白推开了木门。

%> 进入客栈

所有人突然停止交谈。

%% 后院

雨声忽然停了。
```

MarkdownKit 应解析出：

```text
Document
├── Heading: 第七章 江湖夜雨
├── Scene: 客栈
│   ├── Paragraph
│   ├── Beat: 进入客栈
│   └── Paragraph
└── Scene: 后院
    └── Paragraph
```

`%%` 不是二级标题的替代显示，而是一个真正有范围、有 ID、有子内容的语义区段。

### 4.2 规则类型

首版规则接口应支持：

- `InlineRule`：行内范围，如 `==重点==`。
- `LineRule`：单行语义标记。
- `SeparatorRule`：结构分隔线。
- `SectionRule`：从当前标记延伸到下一个同级或上级标记。
- `ContainerRule`：成对的开始/结束标记。
- `ReferenceRule`：文档或业务对象引用。

规则由宿主注册，不把 `scene`、`beat`、`character` 写死在 MarkdownKit 内核。

示例：

```qml
markdownDocument.rules: [
    { name: "scene", marker: "%%", level: 1, kind: "section" },
    { name: "beat", marker: "%>", level: 2, kind: "section" },
    { name: "highlight", marker: "==", closing: "==", kind: "inline" }
]
```

### 4.3 解析上下文

自定义规则必须遵守：

- 代码围栏内不解析自定义规则。
- 行内代码内不解析自定义规则。
- 转义符号不触发规则。
- 规则冲突有优先级。
- 未识别规则保留原文。
- 禁用规则后正文仍然可读。
- 规则边界与显示样式分离。

### 4.4 节点模型

节点至少包含：

```text
id
 type
kind
level
ordinal
title
start
end
headerStart
headerEnd
contentStart
contentEnd
parentId
attributes
children
```

稳定 ID 与显示序号分离。插入新场景后，原场景序号变化，但稳定 ID 不得随序号改变。

公开查询：

```qml
document.nodesByType("scene")
document.nodeAt(position, "scene")
document.replaceNodeContent(nodeId, text)
document.moveNode(nodeId, targetId, before)
editor.scrollToNode(nodeId)
editor.selectNode(nodeId)
```

---

## 5. 批注系统

MarkdownKit 不设计侧边栏批注。批注必须直接附着在正文范围上。

### 5.1 显示形态

同一批注线程支持以下显示方式：

1. `hidden`：完全隐藏。
2. `marker`：只显示角标。
3. `popup`：点击角标显示浮动批注面板，不改变正文布局。
4. `summary`：将同一批注面板嵌入锚点所在段落下方。

浮窗和段下嵌入由按钮切换。两者默认只显示最新一条记录，可在面板内展开或收起历史。历史不是独立显示形态，旧数据中的 `timeline` 按 `summary` 兼容。可见且有效的批注范围在正文中显示下划线，不修改 Markdown 源码。

固定显示的批注必须真实占据正文布局空间，后续文字向下移动；不能用覆盖层遮住正文。

### 5.2 批注线程与时间线

一段文字可能有多次批注，因此批注分为：

```text
AnnotationAnchor
└── AnnotationThread
    ├── AnnotationEntry
    ├── AnnotationEntry
    └── AnnotationEntry
```

线程包含：

- thread ID。
- document ID。
- start/end 半开范围。
- 稳定节点 ID。
- 原始引文。
- 前文和后文上下文。
- 基准 revision。
- orphan 状态。
- resolved 状态。
- mode。
- entries 时间线。

每条记录包含：

- author。
- authorType。
- content。
- UTC 时间。
- 当时 revision。
- 当时引文。
- kind：comment、reply、system、resolution 等。

### 5.3 批注锚点更新

编辑正文后：

- 锚点前插入文字：整体偏移。
- 锚点后插入文字：不变。
- 锚点内部插入：按边界策略扩展。
- 删除整个锚点：标记失联。
- 移动整个场景：跟随稳定节点 ID。
- 出现多个相同引文：不能猜测，标记待重新定位。
- 撤销删除：恢复原锚点。

批注永远不能静默挂到另一段相同文本上。

---

## 6. 修订差异系统

修订候选与正式正文分离。

```text
正式正文 R10
├── 候选 A
├── 候选 B
└── 候选 C
```

用户必须明确接受后，候选才通过正文事务写入。

### 6.1 差异层级

1. 文档结构差异：场景新增、删除、移动。
2. 块级差异：段落、标题、列表、代码块。
3. 行内差异：中文字符、词语、标点和格式。

### 6.2 显示

- 删除文字：删除线和删除色。
- 新增文字：插入色和底纹。
- 修改文字：删除和新增并列或内联显示。
- 结构移动：移动标记。
- 不只依赖红绿颜色，必须有符号或文字说明。

### 6.3 操作

```qml
revision.begin(start, end)
revision.append(token, chunk)
revision.finish(token)
revision.acceptChange(id)
revision.rejectChange(id)
revision.acceptAll()
revision.rejectAll()
revision.cancel(token)
```

要求：

- 候选绑定 baseRevision。
- 正文变化后旧候选失效。
- 接受单项是一次可撤销事务。
- 拒绝不修改正文。
- 重复接受幂等。
- AI 或外部候选不能覆盖用户后来编辑的内容。

---

## 7. 流式 Markdown 渲染

流式组件接收外部 token，不负责网络和模型。

### 7.1 流式模式

- 流式阅读预览。
- 流式插入候选。
- 流式修订建议。
- 流式场景规划。

### 7.2 不完整语法

流式解析必须处理：

- 未闭合粗体。
- 未闭合斜体。
- 未闭合代码块。
- 未闭合链接。
- 未闭合自定义容器。
- 尚未完整的表格。
- 尚未完整的场景标记。

内部区分：

```text
StableRegion
PendingRegion
IncomingChunk
```

稳定区域尽量复用，pending 区域可以重新解析。完成时必须校准，保证分片输入的结果与一次性完整解析一致。

### 7.3 流式候选

流式修订只能进入候选层：

```text
原文
└── 正在生成的候选卡片
    ├── 查看差异
    ├── 接受
    ├── 拒绝
    ├── 插入下方
    └── 替换原文
```

取消、切换文档、迟到响应和重复完成都必须通过 token 与 revision 校验。

---

## 8. 布局和 Decoration

文档显示结构不等于正文结构。

```text
DocumentContent
├── Paragraph
├── Paragraph
└── Paragraph

VisualDocument
├── Paragraph
├── AnnotationTimeline
├── RevisionCard
└── Paragraph
```

附加显示分为：

- `InlineDecoration`：角标、行内标记。
- `FlowDecoration`：段落下方批注、修订卡片，会占布局空间。
- `OverlayDecoration`：下划线、悬浮提示，不占布局空间。
- `PopupDecoration`：浮动窗口。

批注、修订、语法提示和自定义节点都应复用 Decoration 机制，不复制一套单独布局逻辑。

---

## 9. 公开模块结构

```text
markdown-kit/
├── src/
│   ├── core/
│   ├── parser/
│   ├── syntax/
│   ├── editor/
│   ├── layout/
│   ├── theme/
│   ├── annotations/
│   ├── revision/
│   └── streaming/
├── qml/
│   ├── editor/       MarkdownEditor、MarkdownInputHandler、MarkdownSearchBar、MarkdownSourceEditor
│   ├── controls/     MarkdownView、MarkdownText
│   ├── annotations/  AnnotationLayer、AnnotationTimeline
│   ├── revisions/    RevisionLayer、RevisionInlineMark
│   └── streaming/    StreamingMarkdownView
├── examples/
├── tests/
├── README.md
└── docs/
```

核心类型：

```text
MarkdownDocument
MarkdownEditor
MarkdownView
MarkdownSourceEditor
AnnotationModel
MarkdownRevision
MarkdownStream
MarkdownTheme
SyntaxRegistry
DecorationManager
```

MarkdownKit 与 `DesignKit` 同级：

```cmake
add_subdirectory(design-kit)
add_subdirectory(markdown-kit)
add_subdirectory(moyu-app)
```

---

## 10. 宿主接入边界

宿主负责：

- 从数据库或文件读取 Markdown。
- 调用 `document.resetContent(id, markdown)`。
- 监听 `edited` 并保存 `document.markdown`。
- 持久化 `annotations.snapshot()`。
- 持久化修订历史和候选。
- 提供业务对象引用解析。
- 提供网络/AI 流式 token。
- 决定批注、修订和流式候选的生命周期。

MarkdownKit 不负责：

- 直接写文件。
- 自动连接 AI。
- 直接修改业务数据库。
- 解释人物、章节、项目等业务对象。

---

## 11. Playground 验收内容

Playground 不是静态宣传页，必须证明真实交互。

### 11.1 基准正文

```markdown
# 第七章 江湖夜雨

%% 客栈

沈秋白推开了 **木门**。

%> 进入客栈

所有人突然停止交谈。

%% 后院

雨声忽然停了。
```

### 11.2 必须可操作

- 点击正文并输入文字。
- 输入 `## 标题` 时视觉上是标题，不显示 `##`。
- 输入粗体时视觉上是粗体。
- 修改标题后 Markdown 原文保留正确结构。
- 点击场景导航跳转。
- 选中一句话添加批注。
- 展开批注时间线，添加回复。
- 删除批注范围后显示失联。
- 生成修订候选。
- 查看新增/删除差异。
- 接受修订后正文改变。
- 拒绝修订后正文不变。
- 分片生成流式 Markdown。
- 取消流式生成后不再追加文字。
- Ctrl+Z / Ctrl+Y 正常工作。

---

## 12. 测试门禁

### 12.1 文档内核测试

- 基础替换。
- 多次撤销/重做。
- Emoji 和代理对边界。
- UTF-8/UTF-16 映射。
- 场景节点识别。
- 围栏代码忽略场景标记。
- 稳定 ID。
- 节点移动。
- 未知语法保留。

### 12.2 编辑器测试

- QML 创建 `MarkdownEditor`。
- 文本可输入。
- MarkdownText 渲染。
- 选区操作。
- Ctrl+B / Ctrl+I。
- 源码与富文本结果一致。
- 中文输入法人工验收。

### 12.3 批注测试

- 添加线程。
- 添加多条回复。
- 段前插入文字后锚点偏移。
- 删除范围后 orphan。
- 唯一引文重定位。
- 重复引文不猜测。
- 批注不进入正文复制。
- 段下时间线真实占布局空间。

### 12.4 修订测试

- 单段替换。
- 多段差异。
- 插入和删除。
- 过期候选拒绝接受。
- 接受后可撤销。
- 拒绝不改正文。

### 12.5 流式测试

- 分片追加。
- 乱 token 拒绝。
- 取消后迟到片段拒绝。
- 未闭合 Markdown。
- 流结束结果与完整解析一致。
- 流式候选不改正式正文。

---

## 13. 性能目标

待实机测量，目标不是当前已达成事实：

- 普通章节输入 P95 ≤ 16ms。
- 10 万字输入 P95 ≤ 32ms。
- 5,000 字首次渲染 ≤ 100ms。
- 10 万字首次渲染 ≤ 500ms。
- 1000 条批注压力测试。
- 长文档按章节分片，不要求一次加载整本书。

监控：

- 解析耗时。
- 富文本投影耗时。
- 布局耗时。
- QML 对象数。
- 批注锚点重定位耗时。
- 流式刷新频率。

---

## 14. 分阶段实现路线

### P0：编辑闭环

先只做一个真正可编辑的富文本 Markdown 编辑器：

- `TextEdit.MarkdownText`。
- 原文事务同步。
- 撤销重做。
- 中文输入法。
- 标题、粗体、斜体、引用、列表。
- 光标和选区。

没有这一阶段，后续批注和修订都没有基础。

### P1：文档结构

- AST/节点树。
- `SectionRule`。
- 场景/节拍节点。
- 节点范围和稳定 ID。
- 场景导航。

### P2：文内批注

- Anchor。
- Thread/Entry。
- 角标。
- 浮窗。
- 段下嵌入；浮窗和嵌入共用可展开的历史记录。
- 失联与重定位。

### P3：修订

- 文档/块/行内 diff。
- 候选层。
- 接受/拒绝。
- 修订时间线。
- 过期保护。

### P4：流式

- token 会话。
- 增量解析。
- 稳定区/pending 区。
- 流式预览。
- 流式修订候选。

### P5：性能和接入

- 长文档分片。
- QML 虚拟化。
- CMake 安装和消费测试。
- MoyuApp 接入。
- 输入法、可访问性和人工回归。

---

## 15. 当前已知风险

1. Qt `TextEdit.MarkdownText` 适合展示和基础编辑，但不自动提供完整 Typora 语义编辑；需要自定义光标、语法隐藏和源码事务映射。
2. 行内 QML 控件会影响光标、换行和复制，必须与普通文本分级实现。
3. 批注段下布局不能只用 Overlay，否则会覆盖正文而不挤占高度。
4. 外部文档修改会使批注和修订失联，必须保留引文和上下文，不能猜测。
5. 流式 Markdown 的不完整语法会导致前文重新解析，必须限制重排范围。
6. Windows 中文输入法是验收阻塞项，不能只靠离屏测试。
7. 构建器或 `moc` 环境失败时，不能把“CMake 配置成功”说成“项目构建通过”。

---

## 16. 完成定义

只有同时满足以下条件，MarkdownKit 才能称为第一版完成：

- 正文可以直接输入和编辑。
- `## 标题` 在编辑表面显示为标题，而不是原始符号。
- Markdown 原文仍能正确保存。
- 撤销/重做可靠。
- 场景区段可查询、跳转和导航。
- 批注角标、浮窗、段下时间线可用。
- 批注有多次记录和失联处理。
- 修订差异可显示、接受、拒绝和撤销。
- 流式预览可追加、取消和拒绝迟到片段。
- Playground 展示真实交互，不用静态内容冒充编辑器。
- Qt Test 和 QML 测试在目标构建环境实际执行。
- 文档明确区分已实现、已验证、未实现和待验收内容。
