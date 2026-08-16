# Java / Spring Boot 规范

> 本文件由 SKILL.md 索引：检测到 Java/Spring 技术栈（pom.xml/build.gradle/Application.java）时读取。

## 1.1 项目结构（按域组织）

> 按域分包 + Controller/Service/Repository 分层适合业务较复杂的系统（SKILL.md 的 M/L 级）。小项目可简化：单包 + 少量类即可，但三条原则不变——Controller 只做翻译、依赖注入不 new、业务逻辑不进 Controller。

```
com.example.myapp
├── order/
│   ├── OrderApplicationService.java   # use case 层
│   ├── Order.java                     # 领域模型（尽量贫血富化：行为内聚）
│   ├── OrderRepository.java           # 接口（应用层定义）
│   └── web/OrderController.java       # 适配层：controller 只是翻译 HTTP↔use case
├── customer/
│   └── ...
└── common/                            # 仅真正的跨域共享（异常、工具）
```

- 禁止"默认包"（无 package 声明）；包名用反域名 `com.example.project`。
- 分层放同一包内（`web/` 子包），而不是按 `controller/`、`service/` 建顶层目录。需要强模块边界时用 Spring Modulith（`@ApplicationModule`）让编译器检查依赖方向。
- Controller 只做参数解析与响应包装，业务逻辑在 Application Service。

## 1.2 Java 21+ 现代写法

```java
// record：不可变 DTO，替代 Lombok 写 getter/setter
public record CreateOrderRequest(@NotNull Long customerId, @NotBlank String items) {}

// sealed：显式限制继承
public sealed interface Payment permits CreditCard, BankTransfer {}

// 虚线程（JDK 21+；Spring Boot 3.2+ 与 4.x 支持；spring.threads.virtual.enabled 默认随版本演进，
// 以项目实际版本官方文档为准）
spring.threads.virtual.enabled=true
spring.main.keep-alive=true   // 虚线程是 daemon，防 JVM 提前退出
```

- **构造器注入**，禁止字段注入（`@Autowired` 字段）；`@RequiredArgsConstructor` 或直接写构造器。
- **类型化配置**用 `@ConfigurationProperties`（配一个 POJO + `@ConfigurationPropertiesScan`），不要散落 `@Value`。
- 自定义异常统一走 `@RestControllerAdvice` 返回 RFC 9457 `ProblemDetail`，业务异常不靠返回码约定。

## 1.3 Controller / Service 示例

```java
@RestController
@RequestMapping("/api/orders")
public class OrderController {
    private final OrderApplicationService service;

    public OrderController(OrderApplicationService service) { this.service = service; }

    @PostMapping
    ResponseEntity<OrderDto> create(@Valid @RequestBody CreateOrderRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.create(req));
    }
}

// 全局异常处理：一个类收口，日志只写一次
@RestControllerAdvice
public class GlobalExceptionHandler {
    @ExceptionHandler(BusinessException.class)
    ProblemDetail handle(BusinessException ex) {
        return ProblemDetail.forStatusAndDetail(ex.getStatus(), ex.getMessage());
    }
}
```

## 1.4 JPA 规则

- **防 N+1**：`@EntityGraph(attributePaths = "items")` 或 JPQL `JOIN FETCH`；集合默认懒加载，不要在生产代码里依赖懒加载穿透（会 N+1 或 LazyInitializationException）。
- 查询用分页 `Pageable`；只取需要字段用 DTO 投影（`interface Projection` 或 `ConstructorExpression`）。
- 实体上避免暴露 setter 污染：领域行为用方法（`order.cancel()`），不用 getter/setter 链。
- `@Transactional` 只放在需要事务的 service 方法上，读操作看情况（`readOnly=true`）。

## 1.5 验证命令

```
mvn -q compile && mvn test        # 或
./gradlew compileJava test        # 或 ./gradlew check（含 checkstyle/spotbugs 时）
```

JUnit 5 + AssertJ/Mockito；Controller 测试用 `@WebMvcTest`，集成测试用 `@SpringBootTest` + Testcontainers。

## 1.6 优秀案例参考

- Spring Boot 官方参考文档（Code Structure / Testing / Virtual Threads 章节）：https://docs.spring.io/spring-boot/index.html
- Spring Modulith（官方项目）：https://spring.io/projects/spring-modulith
- Spring Boot 3 模式示例（个人教学仓库，star 数少，仅作模式参考，不视为行业标准）：https://github.com/mohsinds/spring-boot-enterprise-patterns
