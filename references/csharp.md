# C# / .NET 规范

> 本文件由 SKILL.md 索引：检测到 C#/.NET 技术栈（.sln/.csproj/Program.cs）时读取。

## 1.1 解决方案结构（按复杂度分层）

> 四层结构（Domain/Application/Infrastructure/WebApi）适合**复杂或长生命周期**的系统（SKILL.md 的 L 级）。中小型项目不必强行拆四层：单项目 + 文件夹分层，或垂直切片（按 feature 建文件夹）即可——**依赖方向保持一致**：业务逻辑不依赖框架细节，数据访问不渗入业务逻辑。

```
MyApp.sln
├─ MyApp.Domain          # 实体、值对象、业务规则。零外部依赖，无 EF Core 注解
├─ MyApp.Application     # Use cases、接口、DTO（CQRS 的 Command/Query 放这里）
├─ MyApp.Infrastructure  # EF Core DbContext、仓储实现、外部服务适配
└─ MyApp.WebApi          # 入口（组合根）：Program.cs 中做全部 DI 装配
```

依赖方向：`WebApi → Infrastructure → Application → Domain`，禁止反向引用。Domain 不引用任何 NuGet 包（EF Core、Json.NET 都不行，映射放 Infrastructure）。

## 1.2 现代 C# 写法（.NET 9/10）

```csharp
namespace MyApp.Domain.Orders;               // file-scoped namespace

public sealed class Order                         // sealed：防随意继承
{
    public Guid Id { get; private set; }
    private Order(Guid id) => Id = id;
}

public record CreateOrderCommand(Guid CustomerId);  // record：不可变 DTO
public record OrderDto(Guid Id, Guid CustomerId);   // API 返回用 record，不暴露实体
```

- 构造器注入优先，不要 `new` 依赖。
- 尽量用表达式体成员（`=>`）、主构造函数，代码更短更清晰。

## 1.3 Use Case 与分层示例

```csharp
// Application 层：只依赖接口，不依赖 EF Core
public interface IOrderRepository
{
    Task<Order?> GetByIdAsync(Guid id, CancellationToken ct);
    Task AddAsync(Order order, CancellationToken ct);
    Task<int> SaveChangesAsync(CancellationToken ct);
}

public sealed class CreateOrderHandler
{
    private readonly IOrderRepository _repo;
    public CreateOrderHandler(IOrderRepository repo) => _repo = repo;

    public async Task<Guid> Handle(CreateOrderCommand cmd, CancellationToken ct)
    {
        var order = new Order(cmd.CustomerId);
        await _repo.AddAsync(order, ct);
        await _repo.SaveChangesAsync(ct);
        return order.Id;
    }
}

// Infrastructure 层：实现接口
public sealed class EfOrderRepository(AppDbContext db) : IOrderRepository
{
    public async Task<Order?> GetByIdAsync(Guid id, CancellationToken ct) =>
        await db.Orders.AsNoTracking().FirstOrDefaultAsync(o => o.Id == id, ct);

    public async Task AddAsync(Order order, CancellationToken ct) =>
        await db.Orders.AddAsync(order, ct);

    public async Task<int> SaveChangesAsync(CancellationToken ct) =>
        await db.SaveChangesAsync(ct);
}

// WebApi（组合根）：唯一允许 new/装配具体实现的地方
builder.Services.AddDbContext<AppDbContext>(o =>
    o.UseSqlServer(builder.Configuration.GetConnectionString("Default")));
builder.Services.AddScoped<IOrderRepository, EfOrderRepository>();
```

## 1.4 EF Core 规则

- **一切 I/O 用 async**：`ToListAsync`/`FirstOrDefaultAsync`/`SaveChangesAsync` 等；`Where`/`OrderBy` 无 async 版本（不执行查询，无需）。
- **DbContext 生命周期 Scoped**，一个请求一个实例；同一实例禁止并行操作（先 await 完再发起下一个）。
- **只读查询用 `AsNoTracking()`**，减少追踪开销。
- **避免 N+1**：需要关联数据用 `Include`/`ThenInclude` 预加载，或 `Select` 投影只取所需字段。
- **迁移管理 schema**：`dotnet ef migrations add X` + `dotnet ef database update`，禁止手工改库。
- 所有查询方法传 `CancellationToken`。

```csharp
var orders = await db.Orders
    .Where(o => o.CustomerId == customerId)
    .Include(o => o.Items)                      // 预加载，防 N+1
    .Select(o => new OrderListItemDto(o.Id, o.Items.Count))  // 投影，只取要的列
    .ToListAsync(ct);
```

## 1.5 验证命令

```
dotnet build                 # 编译全绿
dotnet test                  # xUnit/NUnit/MSTest 全绿
dotnet format --verify-no-changes   # 若项目配置了 format，作为格式门禁
```

修改 API 契约（DTO、路由、请求/响应）后必须检查前端/其他调用方是否同步。

## 1.6 优秀案例参考

- Clean Architecture 参考实现（权威模板，18k+ stars，.NET 10）：https://github.com/ardalis/CleanArchitecture
- Jason Taylor Clean Architecture 模板（20k+ stars，.NET 10 + Aspire）：https://github.com/jasontaylordev/CleanArchitecture
- Microsoft .NET 架构指南（官方）：https://dotnet.microsoft.com/en-us/learn/dotnet/architecture-guides
- EF Core 异步编程官方文档：https://learn.microsoft.com/en-us/ef/core/miscellaneous/async
