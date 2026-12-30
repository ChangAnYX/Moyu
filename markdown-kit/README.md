# MarkdownKit

`MarkdownKit` 是与 `DesignKit` 同级的原生 Qt Quick 文档组件库。它不负责文件管理、数据库、网络或模型调用；宿主通过 `MarkdownDocument` 提供正文、规则、批注快照和流式片段。

## 已有组件

- `MarkdownDocument`：Markdown 原文、修订号、撤销/重做、源码位置与 UTF-8/UTF-16 转换、区段规则索引。
- `MarkdownEditor`：单一原生富文本实时所见即所得编辑表面；Markdown 原文由 `MarkdownDocument.markdown` 持有；批注和修订层挂在正文坐标上。
- `AnnotationModel`：角标线程、段下嵌入、浮窗及历史记录、回复、解决、失联和保守重定位。
- `MarkdownRevision`：冻结基线、结构/块/行内差异、场景移动候选、历史记录、过期保护、单项/全部接受拒绝、插入下方、替换原文和撤销。
- `MarkdownStream`：Stable/Pending 分区、围栏/容器保守提交、代理对边界、token 校验、批量刷新、取消和迟到片段丢弃。
- `MarkdownView`、`MarkdownSourceEditor`、`StreamingMarkdownView`：只读、源码和独立流式预览。

## 构建

```cmake
find_package(Qt6 6.10 REQUIRED COMPONENTS Quick QuickControls2 Qml Gui Test)
add_subdirectory(markdown-kit)
target_link_libraries(APP PRIVATE MarkdownKit MarkdownKitplugin)
```

模块 URI：

```qml
import MarkdownKit as MK
```

独立演示目标为 `MarkdownKitPlayground`。测试目标为 `tst_document`、`tst_annotations`、`tst_revision` 和 `tst_markdownqml`。

## 最小用法

```qml
MK.MarkdownEditor {
    id: editor
    sectionStyle: "heading" // heading / divider / minimal / hidden
    document.rules: [
        { name: "scene", marker: "%%", level: 1 },
        { name: "beat", marker: "%>", level: 2 }
    ]

    Component.onCompleted: document.resetContent(
        "chapter-001",
        "%% 客栈\n沈秋白推开了木门。\n\n%% 后院\n雨声停了。"
    )
}
```

宿主监听 `edited`，按自己的保存策略持久化 `document.markdown`。批注使用 `editor.annotations.snapshot()` 单独保存；修订只在 `acceptChange()`/`acceptAll()` 后进入正文事务。`MarkdownStream` 的内容只是候选预览，不会自动写入正文。

## 自定义区段规则

区段规则不是普通 `##` 标题替代品，而是语义边界。`%% 客栈` 从这一行开始，直到下一个同级或上级标记；`nodesByType("scene")` 返回稳定 ID、标题、序号、源码范围和内容范围。`kind: "inline"` 可声明基础行内标记。代码围栏中的行首标记不会建立区段。

支持 `section`、`container`、`line`、`separator`、`inline`、`reference`，也可使用 `SectionRule` 等名称。成对规则的结束串用 `closing` 指定，默认同 `marker`。冲突时先看 `priority`（高者优先），再看标记长度和声明顺序。设 `enabled: false` 可停用规则，不改正文。

```qml
const scenes = editor.document.nodesByType("scene")
const first = scenes[0]
if (first) editor.selectNode(first.id)
if (scenes.length > 1) editor.document.moveNode(scenes[1].id, first.id, true)
```

点击演示顶部场景导航跳转，长按选中整段。用 `nodeAt(position, type)`、`nodeById(id)` 查询，`children` 是子节点 ID 数组。位置为 UTF-16 半开范围。`replaceNodeContent(id, text)` 替换内容；`moveNode(id, targetId, before)` 只支持同父同级区段。稳定 ID 不依赖显示序号。跨会话先设置相同规则、调用 `resetContent`，再依次恢复 `restoreStructure(structureSnapshot)` 和 `annotations.restore(annotationSnapshot)`。结构快照由 `document.structureSnapshot()` 导出，要求文档 ID、正文指纹和节点键一致。

## 批注模型

批注不在 MarkdownKit 内置侧边栏。线程挂在源码半开范围上，被批注的文字有下划线。`popup` 点击角标打开浮窗，`summary` 把同一面板嵌入段下并推开正文。两种方式默认显示最新一条，可展开历史；旧 `timeline` 仅作兼容。每条线程有多个按追加顺序存储、带 UTC 时间的 `entries`；正文删除导致的失联会保留线程，不会猜测挂到重复文本上。

选中文字或将光标放入非空段，按 Ctrl+Alt+M 添加批注，Esc 取消。演示顶部按钮切换浮窗和段下嵌入；同一起点的浮窗批注共用角标，重复点击切换线程。失联线程不占原段空间，选中新文字后点击“待定位”找到线程，再用当前选区重新锚定。正文改变后，旧草稿不能直接提交到原坐标。

`add(start,end,content,author,authorType)` 与 `reply(id,content,author,authorType)` 默认作者类型为 user。线程保留原始 `quote`、最新有效的 `currentQuote`、上下文和节点 ID。回复、解决、重新打开、重新定位均追加记录。快照与正文一致时恢复精确选区；内容变化时仅自动匹配唯一引文，重复或缺失则待定位。切换文档前由宿主保存各自的快照。

每条记录的 `quote` 保存写入时的选区原文，不随之后的正文编辑改变。历史展开时逐条显示当时原文；最新记录仅在引文有变化或锚点失联时显示原文。旧快照缺少记录 ID 时自动补齐，缺少历史引文时不猜测。

面板可确认删除单条记录或整组批注。宿主可调用 `annotations.removeEntry(threadId, entryId)` 或 `annotations.remove(threadId)`。最后一条删除后自动移除整组。删除批注不改变 Markdown，也不进入正文撤销栈；宿主应在批注变化后持久化新快照。

## 编辑与快捷键

当前段落显示可编辑的 Markdown 符号，标题字号和行内样式保持生效。切段或正文失焦时收起符号。源码位置按 UTF-16 计数，编辑不拆分字素簇。

| 操作 | 按键或接口 |
| --- | --- |
| 标题 1 至 6、加粗、斜体、删除线、行内代码 | Ctrl+1 至 6、Ctrl+B、Ctrl+I、Ctrl+Shift+S、Ctrl+反引号 |
| 列表 | Ctrl+L；Tab / Shift+Tab 缩进或退级；Enter 延续编号，空项退出；Ctrl+Enter 切换任务 |
| 代码围栏 | 在起始围栏末尾按 Enter，缺少结束围栏时补齐，光标置于块内 |
| 规则管道表格 | Tab / Shift+Tab 移动；Ctrl+Shift+Enter / Backspace 插入下方行或删除数据行；Ctrl+Shift+Insert / Delete 插入右列或删除列 |
| 查找替换 | Ctrl+F / Ctrl+H，Enter / Shift+Enter 循环定位，Esc 关闭。区分大小写，按源码字面量查找，全部替换只占一次撤销 |
| 撤销、重做 | Ctrl+Z、Ctrl+Y 或 Ctrl+Shift+Z |

演示窗口的“编辑”菜单提供表格、查找和图片宽度操作。支持 Ctrl+V 粘贴本机图片文件或调用 `insertImage(url)`，使用本机绝对路径或 file URL。支持 PNG/JPEG/BMP/WebP（需相应 Qt 解码器）。不拉取远程图片，不推断相对路径。选中图片源码或将光标置于其中，调用 `resizeImage(320)` 以等比调整宽度；扩展语法为 `![说明](地址){width=320}`，范围 16 至 2048 px。

剪贴板位图通过 `imagePasteRequested(image)` 交给宿主。宿主负责保存并调用 `insertImage(url)`；演示程序写入自身 AppLocalDataLocation 下的 images 目录。撤销只回退文档，不删除外部文件。

## 目前的边界

当前实现是可运行的第一版内核和 QML 交互骨架：区段 AST、位置映射、基础 Markdown 投影、批注布局、结构/块/行内修订、修订时间线、保守稳定区流式渲染和性能基线已覆盖。完整 CommonMark/GFM AST、复杂嵌套容器、任意复杂块的所见即所得、逐字符 IME 自动语法转换、跨会话历史持久化和真实 Windows IME/首绘性能仍需人工验收。性能数据来自 Debug + offscreen 测试，不能视为真实 UI 设备承诺；未知语法优先保留原文。

完整需求与设计基线见 [`docs/MarkdownKit-完整需求与设计规格.md`](docs/MarkdownKit-完整需求与设计规格.md)。架构、实施步骤、验收样例和取舍见 [`docs/architecture.md`](docs/architecture.md)。
