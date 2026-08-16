# 通用工作流（每个任务都遵守）

> 本文件由 SKILL.md 索引：一切任务开工前先读此文件。

```
① 理解   → 读 README、入口文件、关键模块，搞清架构与业务目标（见 references/understanding.md）
② 定位   → grep/glob 找到所有相关调用点，包括跨层、跨端（后端改接口必须搜前端调用）
③ 计划   → 明确改动点与影响面，复杂任务用 todo 列表（见 references/execution.md 工程化思维）
④ 实现   → 小步提交编辑，匹配既有风格（见 SKILL.md Token 刀刃原则）
⑤ 验证   → 运行下表对应命令，全部通过才完成；失败进入自我纠错回路（见 references/execution.md）
```

## 验证命令速查（按检测到的栈选择）

| 技术栈 | 验证命令 |
|---|---|
| C#/.NET | `dotnet build`；`dotnet test`；`dotnet format --verify-no-changes`（如有） |
| Java/Maven | `mvn -q compile`；`mvn test`；有 Checkstyle 则 `mvn verify` |
| Java/Gradle | `./gradlew compileJava`；`./gradlew test`；`./gradlew check` |
| 前端 | `npm run typecheck`（或 `npx tsc --noEmit`）；`npm run lint`；`npm test`；`npm run build` |
| 跨端改动 | 后端 + 前端两侧都验证；接口契约变更必须同步更新调用方 |

---

# 跨端改动专项（后端 API ↔ 前端）

后端接口任何签名变化（路由、DTO 字段、状态码、错误结构）都算破坏性变更：

1. 先搜前端调用点（grep 接口路径 / 类型名）。
2. 同步更新：后端 DTO → OpenAPI 契约 → 前端生成类型/请求层 → 前端 UI 状态。
3. 错误处理对齐：后端 `ProblemDetails` 的字段前端有对应解析逻辑。
4. 两端各自跑验证命令，全绿才算完成。
