# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述

NextAI Pay Center 是一个基于 **Vite 5 + Vue 3.4 + Vben Admin 2 + Ant Design Vue 4** 构建的多租户支付管理系统前端项目。该项目使用 **pnpm workspace** 进行 monorepo 管理,支持运营端和商户端两个独立应用的开发和部署。

## 项目环境要求

- **Node.js**: >=18.12.0 (推荐使用 20.9.0+)
- **pnpm**: >=9.0.2+ (低版本会导致 pnpm-lock.yaml 失效)
- **包管理器**: 仅允许使用 pnpm (通过 preinstall 脚本强制执行)

## 常用开发命令

### 开发环境

```bash
# 运营端开发服务器 (端口: 13333)
pnpm dev:admin

# 商户端开发服务器 (端口: 14444)
pnpm dev:merchant
```

### 构建打包

```bash
# 构建运营端
pnpm build:admin

# 构建商户端
pnpm build:merchant

# 构建分析 (bundle analyzer)
pnpm build:analyze

# 无缓存构建
pnpm build:no-cache
```

### 代码质量

```bash
# 运行所有 lint 检查 (使用 turbo)
pnpm lint

# ESLint 检查和修复
pnpm lint:eslint

# Prettier 格式化
pnpm lint:prettier

# Stylelint 检查和修复
pnpm lint:stylelint

# TypeScript 类型检查
pnpm type:check
```

### 依赖管理

```bash
# 安装依赖
pnpm install
# 或
pnpm bootstrap

# 完全重装依赖
pnpm reinstall
```

## 项目架构

### Monorepo 结构

项目使用 **pnpm workspace** + **Turbo** 进行 monorepo 管理:

```
dax-pay-ui/
├── apps/                    # 应用目录
│   └── test-server/        # 测试服务器 (开发辅助)
├── internal/               # 内部共享配置包
│   ├── eslint-config/     # ESLint 配置
│   ├── stylelint-config/  # Stylelint 配置
│   ├── ts-config/         # TypeScript 配置
│   └── vite-config/       # Vite 配置
├── packages/              # 共享包
│   ├── hooks/            # 自定义 Vue Hooks
│   └── types/            # TypeScript 类型定义
└── src/                  # 主应用源码
    ├── api/             # API 接口定义
    ├── components/      # 全局组件
    ├── router/          # 路由配置
    ├── store/           # Pinia 状态管理
    ├── views/           # 页面视图
    └── utils/           # 工具函数
```

### 双应用架构

该项目支持两个独立应用,通过环境变量区分:

1. **运营端 (Admin)**: `VITE_GLOB_APP_CLIENT=dax-pay-admin`
   - 开发模式: `.env.admin`
   - 构建模式: `.env.admin-build`
   - API 前缀: `/server`

2. **商户端 (Merchant)**: `VITE_GLOB_APP_CLIENT=dax-pay-merchant`
   - 开发模式: `.env.merchant`
   - 构建模式: `.env.merchant-build`
   - API 前缀: `/server`

### 核心技术栈

- **构建工具**: Vite 5 (使用自定义 `@vben/vite-config`)
- **前端框架**: Vue 3.4 (Composition API)
- **状态管理**: Pinia 2.1.7 + pinia-plugin-persistedstate
- **路由**: Vue Router 4.3.3 (Hash 模式)
- **UI 框架**: Ant Design Vue 4.2.6
- **表格组件**: VXE Table 4.9.19
- **CSS 框架**: UnoCSS 0.59.4
- **代码规范**: ESLint + Prettier + Stylelint
- **图标**: @iconify/iconify
- **HTTP 客户端**: Axios 1.7.9
- **工具库**: lodash-es, dayjs, crypto-js

### 应用初始化流程

参考 `src/main.ts`,应用启动顺序:

1. 配置 Pinia Store (含持久化插件)
2. 初始化内部系统配置 (initAppConfigStore)
3. 注册全局组件 (registerGlobComp)
4. 注册 VXE Table
5. 配置路由 (setupRouter)
6. 配置路由守卫 (setupRouterGuard)
7. 注册全局指令 (setupGlobDirectives)
8. 挂载应用到 `#app`

### 路由架构

- **路由模式**: Hash History (`createWebHashHistory`)
- **路由配置**: `src/router/routes/` (模块化路由)
- **路由守卫**: `src/router/guard/` (权限控制、导航守卫)
- **动态路由**: 支持基于权限的动态路由加载
- **路由重置**: `resetRouter()` 函数用于清除动态路由

### 状态管理架构

- **Store 配置**: Pinia + 持久化插件
- **模块化 Store**: `src/store/modules/` (按功能模块拆分)
- **持久化**: 使用 `pinia-plugin-persistedstate` 实现状态持久化

### API 架构

- **基础 API**: `src/api/common/BaseApi.api.ts` (通用接口)
- **模块化 API**: `src/api/` 下按业务模块组织
- **类型定义**: `src/api/sys/model/` (API 相关类型)

### 组件架构

- **全局组件**: `src/components/` (自动注册)
- **业务组件**: `src/components/Bootx/` (业务相关)
- **基础组件**: Button, Drawer, Modal, Table 等 (二次封装 Ant Design Vue)
- **VXE Table**: 高性能表格组件集成 (通过 `useTable` 注册)

## 开发约定

### 代码风格

- 使用 ESLint + Prettier 进行代码格式化
- 提交前自动运行 lint-staged 检查
- 使用 commitizen (cz-git) 规范提交信息

### TypeScript 配置

- 使用 workspace 共享的 TypeScript 配置 (`@vben/ts-config`)
- 严格模式已启用
- 路径别名: `@/` 指向 `src/`

### 样式管理

- 全局样式: `src/design/index.less`
- 使用 UnoCSS 实现原子化 CSS
- Less 作为 CSS 预处理器
- Ant Design Vue 的样式通过 `ant-design-vue/dist/reset.css` 引入

### API 代理配置

开发环境下,Vite Dev Server 配置了以下代理:

```javascript
// 运营管理端
'/server' → 'http://127.0.0.1:9999'

// 商户端
'/merchant' → 'http://127.0.0.1:9999'
```

### 构建优化

- **依赖预构建**: ECharts, qrcode, @iconify/iconify 等已配置在 `optimizeDeps.include`
- **代码分割**: Vite 自动处理代码分割
- **压缩**: 可配置 gzip/brotli 压缩 (通过 `VITE_BUILD_COMPRESS` 环境变量)
- **内存限制**: 构建时设置 `NODE_OPTIONS=--max-old-space-size=8192`

### Workspace 包使用

内部包通过 `workspace:*` 协议引用:

- `@vben/hooks`: 自定义 Hooks (如 useRequest)
- `@vben/types`: 类型定义
- `@vben/eslint-config`: ESLint 配置
- `@vben/stylelint-config`: Stylelint 配置
- `@vben/ts-config`: TypeScript 配置
- `@vben/vite-config`: Vite 配置

## 关键文件说明

- **vite.config.ts**: Vite 主配置,使用 `@vben/vite-config` 的 `defineApplicationConfig`
- **turbo.json**: Turbo 构建管道配置
- **pnpm-workspace.yaml**: workspace 包定义
- **index.html**: 应用入口 HTML
- **.env.***: 多环境配置文件

## License

Apache License Version 2.0
