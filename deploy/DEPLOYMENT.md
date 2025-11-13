# NextAI Pay Center - 单域名生产环境部署指南

## 📋 部署架构

本项目采用**单域名、单服务器**部署方案,通过路径区分不同应用:

```
https://your-domain.com/
├── /api/        → 后端 API 接口 (代理到 :9999)
├── /admin/      → 运营端前端页面
└── /merchant/   → 商户端前端页面
```

## 🎯 部署目标

- ✅ 一个域名访问所有服务
- ✅ 前后端部署在同一台服务器
- ✅ Nginx 统一处理路由和代理
- ✅ 支持 SPA 路由 (Vue Router Hash 模式)
- ✅ 静态资源缓存优化
- ✅ 支持 WebSocket 连接

---

## 🚀 快速部署 (推荐)

### 方式一: 使用自动化脚本

```bash
# 1. 进入项目目录
cd /path/to/dax-pay-ui

# 2. 运行部署脚本
./deploy/deploy.sh
```

脚本会自动完成:
- ✅ 环境检查
- ✅ 安装依赖
- ✅ 构建运营端和商户端
- ✅ 部署到服务器目录
- ✅ 配置 Nginx
- ✅ 重载服务

---

## 📝 手动部署步骤

### 1. 环境准备

**服务器要求:**
- Ubuntu 20.04+ / CentOS 7+
- Node.js >= 18.12.0
- pnpm >= 9.0.2
- Nginx >= 1.18
- 后端服务运行在 `127.0.0.1:9999`

**安装 Node.js 和 pnpm:**
```bash
# 安装 Node.js (使用 nvm)
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
source ~/.bashrc
nvm install 20

# 安装 pnpm
npm install -g pnpm
```

**安装 Nginx:**
```bash
# Ubuntu/Debian
sudo apt update
sudo apt install nginx

# CentOS/RHEL
sudo yum install nginx
```

### 2. 构建前端应用

```bash
# 进入项目目录
cd /path/to/dax-pay-ui

# 安装依赖
pnpm install

# 构建运营端 (输出到 dist-admin/)
pnpm build:admin

# 构建商户端 (输出到 dist-merchant/)
pnpm build:merchant
```

### 3. 部署到服务器

```bash
# 创建部署目录
sudo mkdir -p /var/www/dax-pay

# 复制构建产物
sudo cp -r dist-admin /var/www/dax-pay/
sudo cp -r dist-merchant /var/www/dax-pay/

# 设置权限
sudo chown -R www-data:www-data /var/www/dax-pay
sudo chmod -R 755 /var/www/dax-pay
```

### 4. 配置 Nginx

```bash
# 复制 Nginx 配置文件
sudo cp deploy/nginx.conf /etc/nginx/sites-available/dax-pay.conf

# 创建软链接启用配置
sudo ln -s /etc/nginx/sites-available/dax-pay.conf /etc/nginx/sites-enabled/

# 修改配置文件中的域名
sudo nano /etc/nginx/sites-available/dax-pay.conf
# 将 "your-domain.com" 替换为你的实际域名

# 测试 Nginx 配置
sudo nginx -t

# 重载 Nginx
sudo systemctl reload nginx
```

### 5. 启动后端服务

确保后端服务运行在 `127.0.0.1:9999`:

```bash
# 检查后端服务是否运行
curl http://127.0.0.1:9999/health

# 如果未运行,启动后端服务
# (根据你的后端项目实际情况启动)
```

### 6. 验证部署

访问以下地址验证部署:

```bash
# 运营端
http://your-domain.com/admin/

# 商户端
http://your-domain.com/merchant/

# API 接口 (测试)
curl http://your-domain.com/api/health
```

---

## 🔧 配置说明

### 环境变量配置

**运营端 (`.env.admin-build`):**
```env
VITE_GLOB_APP_TITLE=NextAI Pay Center 运营端
VITE_PUBLIC_PATH=/admin/
VITE_GLOB_API_URL=/api
VITE_GLOB_APP_CLIENT=dax-pay-admin
```

**商户端 (`.env.merchant-build`):**
```env
VITE_GLOB_APP_TITLE=NextAI Pay Center 商户端
VITE_PUBLIC_PATH=/merchant/
VITE_GLOB_API_URL=/api
VITE_GLOB_APP_CLIENT=dax-pay-merchant
```

### Nginx 路由规则

| 路径 | 目标 | 说明 |
|------|------|------|
| `/` | 重定向到 `/admin/` | 根路径默认访问运营端 |
| `/api/*` | 代理到 `http://127.0.0.1:9999/` | 后端 API 接口 |
| `/admin/*` | `/var/www/dax-pay/dist-admin/` | 运营端静态文件 |
| `/merchant/*` | `/var/www/dax-pay/dist-merchant/` | 商户端静态文件 |

### 缓存策略

- **静态资源** (JS/CSS/图片): 缓存 1 年
- **HTML 文件**: 不缓存
- **_app.config.js**: 不缓存 (支持运行时修改配置)

---

## 🔐 HTTPS 配置 (推荐)

### 使用 Let's Encrypt 免费证书

```bash
# 安装 Certbot
sudo apt install certbot python3-certbot-nginx  # Ubuntu
sudo yum install certbot python3-certbot-nginx  # CentOS

# 自动配置 HTTPS
sudo certbot --nginx -d your-domain.com

# 测试自动续期
sudo certbot renew --dry-run
```

### 手动配置 SSL 证书

如果你已有 SSL 证书,编辑 [deploy/nginx.conf](nginx.conf) 并取消 HTTPS 部分的注释:

```nginx
server {
    listen 443 ssl http2;
    server_name your-domain.com;

    ssl_certificate /path/to/your/certificate.crt;
    ssl_certificate_key /path/to/your/private.key;

    # ... 其他配置
}
```

---

## 🎨 运行时配置修改

由于配置被注入到 `_app.config.js` 文件,你可以在**不重新构建**的情况下修改配置:

```bash
# 修改运营端 API 地址
sudo nano /var/www/dax-pay/dist-admin/_app.config.js
# 修改 VITE_GLOB_API_URL 的值

# 修改商户端 API 地址
sudo nano /var/www/dax-pay/dist-merchant/_app.config.js
# 修改 VITE_GLOB_API_URL 的值
```

修改后无需重启服务,刷新浏览器即可生效。

---

## 🐛 常见问题

### 1. 页面刷新后 404 错误

**原因:** Nginx 未正确配置 SPA 路由。

**解决方案:** 确保 Nginx 配置中有 `try_files` 指令:
```nginx
location /admin/ {
    try_files $uri $uri/ /admin/index.html;
}
```

### 2. API 请求 404 错误

**原因:** 后端服务未运行或端口不正确。

**解决方案:**
```bash
# 检查后端服务
curl http://127.0.0.1:9999/health

# 检查 Nginx 代理配置
sudo nginx -t
```

### 3. 静态资源加载失败

**原因:** 路径配置不正确。

**解决方案:** 检查环境变量中的 `VITE_PUBLIC_PATH` 是否正确:
- 运营端: `/admin/`
- 商户端: `/merchant/`

### 4. WebSocket 连接失败

**原因:** Nginx 未正确配置 WebSocket 支持。

**解决方案:** 确保 Nginx 配置中有:
```nginx
proxy_http_version 1.1;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection "upgrade";
```

### 5. 配置修改后不生效

**原因:** 浏览器缓存了旧的 `_app.config.js` 文件。

**解决方案:**
```bash
# 清除浏览器缓存,或强制刷新 (Ctrl+Shift+R)

# 确保 _app.config.js 不被缓存
sudo nano /etc/nginx/sites-available/dax-pay.conf
# 检查是否配置了不缓存策略
```

---

## 📊 性能优化建议

### 1. 启用 Gzip 压缩

已在 [deploy/nginx.conf](nginx.conf) 中配置,确保启用:
```nginx
gzip on;
gzip_types text/plain text/css application/javascript;
```

### 2. 配置 CDN

将静态资源部署到 CDN 可显著提升加载速度:

```bash
# 修改 .env.admin-build 和 .env.merchant-build
VITE_PUBLIC_PATH=https://cdn.your-domain.com/admin/
```

### 3. 启用浏览器缓存

已在 Nginx 配置中设置了合理的缓存策略:
- 静态资源: 1 年
- HTML 文件: 不缓存

### 4. 使用 HTTP/2

在 Nginx 中启用 HTTP/2:
```nginx
listen 443 ssl http2;
```

---

## 🔄 更新部署

当代码有更新时,使用以下步骤重新部署:

```bash
# 方式一: 使用脚本
./deploy/deploy.sh

# 方式二: 手动更新
git pull
pnpm install
pnpm build:admin
pnpm build:merchant
sudo cp -r dist-admin /var/www/dax-pay/
sudo cp -r dist-merchant /var/www/dax-pay/
sudo systemctl reload nginx
```

---

## 📁 目录结构

```
/var/www/dax-pay/
├── dist-admin/              # 运营端构建产物
│   ├── index.html          # 入口 HTML
│   ├── _app.config.js      # 运行时配置
│   ├── assets/             # 静态资源
│   ├── favicon.ico
│   └── logo.png
├── dist-merchant/           # 商户端构建产物
│   ├── index.html
│   ├── _app.config.js
│   ├── assets/
│   ├── favicon.ico
│   └── logo.png
└── backup-YYYYMMDD-HHMMSS/ # 自动备份 (可选)
```

---

## 🔗 相关链接

- [项目 README](../README.md)
- [Nginx 配置文件](nginx.conf)
- [部署脚本](deploy.sh)

---

## 📞 技术支持

如遇到问题,请提交 Issue 或联系技术支持团队。

---

**最后更新:** 2025-11-12
**版本:** v2.11.5
