# 前端（TypeScript / React / Vue）规范

> 本文件由 SKILL.md 索引：检测到前端技术栈（package.json/tsconfig.json/vite|next|nuxt.config）时读取。

## 1.1 TypeScript 基线（任何规模都建议）

> 类型安全不分项目大小：哪怕是一个小工具或组件库，strict + 关键标志位都值得开。以下基线适用于任何规模项目；小项目可以少配一些严格项，但 `strict` 与边界运行时校验是底线。

```jsonc
// tsconfig.json
{
  "compilerOptions": {
    "strict": true,                       // TS 6.0 起编译器默认 true（官方 release notes，
                                          // 2026-03-23 发布）；仍显式声明以兼容旧工具链
    "noUncheckedIndexedAccess": true,     // 数组/对象索引访问带上 undefined（strict 不包含）
    "exactOptionalPropertyTypes": true,   // 可选属性不可赋 undefined（strict 不包含）
    "noFallthroughCasesInSwitch": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true
  }
}
```

- **契约类型生成**：多团队/前后端分离时，从 OpenAPI 或 Prisma schema 生成类型（openapi-typescript / orval / prisma client），让两端不可能漂移；CI 中契约变更即构建失败。
- **静态类型只是编译期承诺，不是运行时校验**：所有外部边界（API 响应、localStorage、URL 参数）必须做运行时校验（zod / valibot）后再进入业务代码。
- 类型就近放置（`Component.types.ts`），只把真正共享的契约放 `types/index.ts` 或共享包。

## 1.2 目录结构（按 feature 组织）

> 小项目（单页应用/小工具）可简化：不强行建 feature 目录，按"页面/组件/逻辑"分几个文件夹即可，但**别退化成纯技术层大杂烩**——同一功能的东西尽量放一起。

```
src/
├── features/
│   ├── orders/
│   │   ├── api/            # 与后端契约绑定的请求层（或 centralized api client）
│   │   ├── components/
│   │   ├── hooks/
│   │   ├── OrderPage.tsx
│   │   └── order.types.ts
│   └── billing/
├── app/ 或 pages/          # 路由与页面装配
├── shared/                 # 真正跨 feature 复用的 UI 基元、工具
└── styles/                 # 设计 tokens、全局样式
```

- 禁止无脑 `components/` 大杂烩目录（两百个文件说明没有边界）。
- 模块别名（`@features/orders`）替代 `../../../` 深链。

## 1.3 组件与状态

- 组件小而专注；容器/页面组件负责数据与状态，展示组件只收 props。
- props 类型化 + `displayName` 或组件名清晰；复合状态用**可辨识联合（discriminated union）**表达：
```ts
type OrderState =
  | { status: "loading" }
  | { status: "error"; message: string }
  | { status: "empty" }
  | { status: "ready"; orders: OrderDto[] };
```
- **三态一等公民**：loading / error / empty 都要有明确 UI 与恢复路径，空态不能是白屏。
- 全局状态按需引入：React 用 Zustand（或 Context 分层）+ 服务端状态用 TanStack Query；Vue 用 Pinia。**不是所有状态都要全局化**——能本地 props 就本地。
- React 性能：列表稳定时 `React.memo`；昂贵计算 `useMemo`；回调依赖稳定 `useCallback`；**先测再优化，禁止无差别 memo 所有组件**。Vue 用 `computed` 做派生状态，避免不必要的 `watch` 深度监听。
- Vue 3 用 `<script setup lang="ts">` + `defineProps<T>()` / `defineEmits<T>()` 获得完整类型推导。

## 1.4 性能（Core Web Vitals）

- 代码分割：路由级 `React.lazy` / `defineAsyncComponent`；超大依赖按需加载。
- 图片：现代格式（AVIF/WebP）、正确尺寸、懒加载（`loading="lazy"`）；图片是首屏慢的头号原因。
- 能 SSR/SSG 就 SSR/SSG（Next.js/Nuxt），早出内容优于大 bundle。
- 性能预算是门禁：bundle 超限让 CI 失败，而不是靠自觉。
- 用真实工具衡量（Lighthouse CI / RUM），不要"凭感觉优化"。

## 1.5 可访问性（WCAG 2.2 AA）

- 语义化 HTML 优先，ARIA 只在语义元素不够时补充；可交互元素必须可键盘操作且有 focus 样式。
- 表单要有 label；图标按钮有 `aria-label`；颜色对比达标；动画尊重 `prefers-reduced-motion`。
- 用 `eslint-plugin-jsx-a11y` / `eslint-plugin-vuejs-accessibility` 进 CI 自动拦截。

## 1.6 样式与自动化

- 一套样式体系（设计 tokens：颜色、间距、圆角集中定义），Tailwind / CSS Modules / CSS-in-JS 都可，关键是全局 token 一致。
- lint + format + typecheck + 单测 + 必要的 E2E（Playwright）全进 CI；质量不依赖个人自觉。

## 1.7 验证命令

```
npm run typecheck      # npx tsc --noEmit
npm run lint           # eslint（含 a11y 插件）
npm test               # vitest/jest + RTL/Vue Test Utils
npm run build          # 产出物 + 性能预算检查（如有）
npx playwright test    # 关键路径 E2E（有配置时）
```

## 1.8 优秀案例参考

- TypeScript 大型代码库实践（strict 旗舰项、生成类型、边界运行时校验，小项目同样适用其中大部分原则）：https://blog.openreplay.com/typescript-best-practices-large-projects/
- TypeScript 6.0 官方 Release Notes（strict 默认 true 等行为变更的权威来源）：https://www.typescriptlang.org/docs/handbook/release-notes/typescript-6-0.html
- 2026 资深前端检查清单（架构/性能/可访问性/自动化）：https://velox.studio/blog/frontend-best-practices-2026-senior-developer-checklist
