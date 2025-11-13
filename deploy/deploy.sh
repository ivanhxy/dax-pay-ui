#!/bin/bash

###############################################################################
# NextAI Pay Center - 生产环境部署脚本
# 用途: 自动构建和部署运营端和商户端到生产服务器
###############################################################################

set -e  # 遇到错误立即退出

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置变量
DEPLOY_DIR="/var/www/dax-pay"
NGINX_CONF_SOURCE="./deploy/nginx.conf"
NGINX_CONF_TARGET="/etc/nginx/sites-available/dax-pay.conf"
NGINX_CONF_ENABLED="/etc/nginx/sites-enabled/dax-pay.conf"

###############################################################################
# 工具函数
###############################################################################

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

###############################################################################
# 步骤 1: 环境检查
###############################################################################
check_environment() {
    log_info "检查部署环境..."

    # 检查 Node.js
    if ! command -v node &> /dev/null; then
        log_error "Node.js 未安装,请先安装 Node.js >= 18.12.0"
        exit 1
    fi
    log_success "Node.js 版本: $(node -v)"

    # 检查 pnpm
    if ! command -v pnpm &> /dev/null; then
        log_error "pnpm 未安装,请运行: npm install -g pnpm"
        exit 1
    fi
    log_success "pnpm 版本: $(pnpm -v)"

    # 检查 Nginx
    if ! command -v nginx &> /dev/null; then
        log_warning "Nginx 未安装,将跳过 Nginx 配置步骤"
        SKIP_NGINX=true
    else
        log_success "Nginx 版本: $(nginx -v 2>&1 | cut -d'/' -f2)"
        SKIP_NGINX=false
    fi

    log_success "环境检查完成!"
}

###############################################################################
# 步骤 2: 安装依赖
###############################################################################
install_dependencies() {
    log_info "安装项目依赖..."

    if [ ! -d "node_modules" ]; then
        pnpm install
    else
        log_info "依赖已存在,跳过安装"
    fi

    log_success "依赖安装完成!"
}

###############################################################################
# 步骤 3: 构建运营端
###############################################################################
build_admin() {
    log_info "开始构建运营端..."

    # 清理旧的构建产物
    if [ -d "dist-admin" ]; then
        log_info "清理旧的运营端构建产物..."
        rm -rf dist-admin
    fi

    # 构建
    pnpm build:admin

    if [ ! -d "dist-admin" ]; then
        log_error "运营端构建失败!"
        exit 1
    fi

    log_success "运营端构建完成! 输出目录: dist-admin/"
}

###############################################################################
# 步骤 4: 构建商户端
###############################################################################
build_merchant() {
    log_info "开始构建商户端..."

    # 清理旧的构建产物
    if [ -d "dist-merchant" ]; then
        log_info "清理旧的商户端构建产物..."
        rm -rf dist-merchant
    fi

    # 构建
    pnpm build:merchant

    if [ ! -d "dist-merchant" ]; then
        log_error "商户端构建失败!"
        exit 1
    fi

    log_success "商户端构建完成! 输出目录: dist-merchant/"
}

###############################################################################
# 步骤 5: 部署到服务器
###############################################################################
deploy_to_server() {
    log_info "部署构建产物到服务器..."

    # 创建部署目录
    sudo mkdir -p "$DEPLOY_DIR"

    # 备份旧版本 (如果存在)
    if [ -d "$DEPLOY_DIR/dist-admin" ] || [ -d "$DEPLOY_DIR/dist-merchant" ]; then
        BACKUP_DIR="$DEPLOY_DIR/backup-$(date +%Y%m%d-%H%M%S)"
        log_info "备份旧版本到: $BACKUP_DIR"
        sudo mkdir -p "$BACKUP_DIR"
        [ -d "$DEPLOY_DIR/dist-admin" ] && sudo mv "$DEPLOY_DIR/dist-admin" "$BACKUP_DIR/"
        [ -d "$DEPLOY_DIR/dist-merchant" ] && sudo mv "$DEPLOY_DIR/dist-merchant" "$BACKUP_DIR/"
    fi

    # 复制新版本
    log_info "复制运营端到 $DEPLOY_DIR/dist-admin"
    sudo cp -r dist-admin "$DEPLOY_DIR/"

    log_info "复制商户端到 $DEPLOY_DIR/dist-merchant"
    sudo cp -r dist-merchant "$DEPLOY_DIR/"

    # 设置权限
    sudo chown -R www-data:www-data "$DEPLOY_DIR"
    sudo chmod -R 755 "$DEPLOY_DIR"

    log_success "部署完成!"
}

###############################################################################
# 步骤 6: 配置 Nginx
###############################################################################
configure_nginx() {
    if [ "$SKIP_NGINX" = true ]; then
        log_warning "Nginx 未安装,跳过配置"
        return
    fi

    log_info "配置 Nginx..."

    # 检查 Nginx 配置文件是否存在
    if [ ! -f "$NGINX_CONF_SOURCE" ]; then
        log_error "Nginx 配置文件不存在: $NGINX_CONF_SOURCE"
        log_info "请确保 deploy/ 目录下有 nginx.conf 文件"
        exit 1
    fi

    # 复制配置文件
    log_info "复制 Nginx 配置到 $NGINX_CONF_TARGET"
    sudo cp "$NGINX_CONF_SOURCE" "$NGINX_CONF_TARGET"

    # 创建软链接
    if [ ! -L "$NGINX_CONF_ENABLED" ]; then
        log_info "创建 Nginx 配置软链接"
        sudo ln -s "$NGINX_CONF_TARGET" "$NGINX_CONF_ENABLED"
    fi

    # 测试 Nginx 配置
    log_info "测试 Nginx 配置..."
    if sudo nginx -t; then
        log_success "Nginx 配置测试通过!"

        # 重载 Nginx
        log_info "重载 Nginx 服务..."
        sudo systemctl reload nginx
        log_success "Nginx 已重载!"
    else
        log_error "Nginx 配置测试失败,请检查配置文件"
        exit 1
    fi
}

###############################################################################
# 步骤 7: 显示访问信息
###############################################################################
show_access_info() {
    log_success "==================== 部署完成! ===================="
    echo ""
    log_info "访问地址:"
    echo "  运营端: http://your-domain.com/admin/"
    echo "  商户端: http://your-domain.com/merchant/"
    echo "  API接口: http://your-domain.com/api/"
    echo ""
    log_info "部署目录: $DEPLOY_DIR"
    echo ""
    log_warning "重要提示:"
    echo "  1. 请修改 Nginx 配置文件中的域名 (your-domain.com)"
    echo "  2. 确保后端服务运行在 127.0.0.1:9999"
    echo "  3. 如需使用 HTTPS,请配置 SSL 证书"
    echo "  4. 生产环境建议启用 Gzip 压缩和浏览器缓存"
    echo ""
    log_success "==================================================="
}

###############################################################################
# 主流程
###############################################################################
main() {
    echo ""
    log_info "==================== NextAI Pay Center 部署脚本 ===================="
    echo ""

    # 执行部署步骤
    check_environment
    install_dependencies
    build_admin
    build_merchant
    deploy_to_server
    configure_nginx
    show_access_info

    echo ""
    log_success "🎉 所有步骤执行完成!"
}

# 运行主流程
main
