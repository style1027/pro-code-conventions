# 跨语言开发规范（架构 / 质量 / 评审 / 验证）

> 本文件由 SKILL.md 索引：架构设计、分层边界、代码评审、质量检查时读取。任何规模项目通用，按 SKILL.md 的 S/M/L 分级取用。

## 1.1 架构与边界

- **依赖规则（Dependency Rule）**：源码依赖只能向内指——核心业务规则不能依赖框架、数据库、UI。Domain 层零外部依赖，框架细节隔离在最外层。**依赖方向这一条不分项目大小都成立**：小项目哪怕只有一个包/目录，也要保证业务逻辑不被框架细节牵着走。
- **按业务/功能组织，而不是按技术分层**：C# 用解决方案分层项目（Domain/Application/Infrastructure/Presentation），Java 用按域分包 + Spring Modulith，前端用 feature 目录。技术层目录（`utils/`、`helpers/`、`services/` 里堆几百个文件）是架构腐化的信号。**小项目同样适用**——只是规模小、目录少，原则不变。
- **边界用接口/契约**：上层定义接口，下层实现（依赖倒置）。数据库（EF Core/JPA）、HTTP 客户端、文件系统不得泄漏进业务层（`DbContext`、`JpaRepository` 泄漏进 use case/controller 是大忌）。接口抽象按需取用：小项目可少抽，但数据访问细节不得渗入业务逻辑。
- **API 契约先行**：公开 API 返回 DTO/record，绝不直接暴露实体；外部契约（OpenAPI）与代码同步演进，多团队时从契约生成类型。
- **组合根（Composition Root）**：依赖注入装配只发生在程序入口（`Program.cs` / `@SpringBootApplication` 所在层 / 前端入口）。
- **模块边界可见**：C# 用项目引用、Java 用 Modulith/模块打包、TS 用 project references + `paths` 别名（如 `@org/billing`），编译器强制执行依赖图，杜绝 `../../../` 深链。
- **按需架构**：小功能不要套大模式（MediatR、CQRS 为复杂长生命周期系统服务，小改动直接写清楚即可），但项目已有的模式必须沿用。

## 1.2 代码质量

- **类型与不可变性**：值对象/DTO 用 record / record class / TS 的 `readonly` 接口；避免可变共享状态。
- **空安全**：C# 开启 `Nullable`，Java 用 `Optional`/`Objects.requireNonNull` 且避免滥用，TS 开启 `strict`（见 references/frontend.md）。
- **小函数、清晰命名**：一个函数只做一件事；命名说清意图；删除死代码而不是注释掉。
- **错误处理**：不在业务层裸吞异常；统一异常 → 结构化错误响应（ASP.NET Core `ProblemDetails` / Spring Boot `ProblemDetails`，RFC 9457）；校验在边界完成（`FluentValidation` / Bean Validation），不要等数据库报错。
- **异步与并发**：I/O 一律异步全链路（`async/await`、`CompletableFuture`/虚拟线程、前端 `async/await` 不阻塞 UI）；传递 `CancellationToken`；共享可变状态用锁/并发集合要有明确理由。
- **可观测性**：结构化日志（不用字符串拼接）；业务关键路径有 trace/metrics（OpenTelemetry）；日志不打印 secrets、不打印大对象全文。
- **安全**：所有外部输入做校验；SQL/查询参数化（EF Core/JPA 自带，杜绝字符串拼 SQL）；身份与权限在边界（后端）校验而非仅前端；**任何情况下不提交、不打印密钥**；`.env`/`appsettings.*.json` 中的敏感值用环境变量注入（`{env:VAR}`）。

## 1.3 代码评审检查清单（审查别人/自己代码时逐项过）

- [ ] 改动是否最小？是否有无关文件被顺带修改？
- [ ] 是否匹配项目既有约定（风格、分层、命名、模式）？
- [ ] 边界是否干净：实体/DbContext/JpaRepository 有没有泄漏出层？
- [ ] 空值与异常路径是否处理？错误响应是否结构化？
- [ ] 异步是否全链路（有没有 `.Result`、`.Wait()`、sync-over-async）？
- [ ] N+1 查询是否避免（有没有在循环里查库/发请求）？
- [ ] 安全：输入校验？权限检查？有无 secrets 进入代码/日志？
- [ ] 性能：有无明显多余渲染/重复查询/大对象传输？
- [ ] 可读性：命名、注释（解释为什么，不解释是什么）、死代码删除？
- [ ] 是否有测试覆盖核心逻辑（尤其修复 bug 时要有回归测试）？
- [ ] 接口/契约变更是否已同步所有调用方（含其他语言端）？

## 1.4 反模式速查（看到即纠正）

| 反模式 | 纠正 |
|---|---|
| 实体/DbContext 直接当 API 返回 | 返回 DTO/record，边界投影 |
| 循环内逐条查库（N+1） | 批量查询/`Include`/`JOIN FETCH`/批量收集 |
| sync-over-async（`.Result`/`.Wait()`/`get()`） | 全链路 async |
| 大控制器/大组件/上帝类 | 拆出 use case/自定义 hook/组合组件 |
| `StringBuilder` 拼 SQL / 拼 HTML | 参数化查询 / 模板转义 |
| 深链 `../../../` 导入 | 模块别名 + 项目引用 |
| 复制粘贴代码块 | 提取共享函数/组件/基类 |
| 注释掉的死代码 | 删除，需要时用 git 找回 |
| try-catch 里写日志再抛 | 让全局异常处理器统一处理，日志只写一次 |
| 前端组件里直接调接口 | 抽 service/api 层（与后端契约绑定） |
