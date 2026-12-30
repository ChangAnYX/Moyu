# MarkdownKit 第四至第六阶段报告

## 第四阶段：修订系统

- `RevisionDiff` 按块、字素簇拆分差异；代码围栏、容器和结构块保持原子性。
- 修订对象携带 `kind/action/baseRevision/documentId`，结构移动候选调用 `MarkdownDocument.moveNode`。
- 单项/全部接受、拒绝、重复接受幂等；接受后正文走一次事务，可撤销。
- 支持“插入下方”“替换原文”和 `RevisionHistory`；正文变化、切换文档、取消和迟到 token 均失效。

## 第五阶段：流式 Markdown

- `MarkdownStream` 区分已稳定文本与 pending 尾部，按空行、围栏和自定义容器保守提交。
- 未闭合粗体、链接、表格、围栏和场景前缀留在 pending，完成时用完整 Markdown 解析结果校准。
- 代理对、CRLF、取消、二次完成和迟到 token 有测试；`StreamingMarkdownView` 复用稳定片段，尾部在流动时按原文显示。
- 示例提供阅读预览、光标处插入、修订建议、场景规划四个入口。

## 第六阶段：性能优化（只优化，不加功能）

基线与优化均使用相同 Debug/offscreen 输入：

| 指标 | 优化前 | 优化后 |
| --- | ---: | ---: |
| 5,000 字模型重建 P95 | 11.4 ms | 9.1 ms |
| 100,000 字模型重建 P95 | 240.5 ms | 168.3 ms |
| 1,000 条批注后单次编辑 | 227.7 ms | 77.4 ms |
| 编辑器 5,000 字首次处理 | 40.7 ms | 41.0 ms |
| 编辑器 100,000 字首次处理 | 659.2 ms | 596.1 ms |

改动集中在无行内规则时跳过逐字规则扫描、节点 ID/父链索引和减少重复锚点查找。未改变 API 或新增功能。完整日志保存在 `build/mk-p0-audit/pre-perf/` 与当前 `tst_*.log`。

## 验证

`check.cmd` 的四个 QtTest 全部通过：`tst_annotations`、`tst_document`、`tst_markdownqml`、`tst_revision`。离屏环境仍有原有字体目录警告；未进行真实 Windows IME 验收。
