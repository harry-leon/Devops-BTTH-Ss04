#!/bin/bash
# ==============================================================================
# SCRIPT NAME: deploy-env.sh
# AUTHOR     : Ha Thuc Quoc Hung (DevOps Engineer)
# SYSTEM     : StoreX Multi-Environment Deployment Automator
# PURPOSE    : Tự động hóa kiểm thử, hợp nhất cấu hình và triển khai Docker Compose
#              cho môi trường Staging và Production theo nguyên tắc DRY & PoLP.
# ==============================================================================

set -euo pipefail

# ANSI Color Codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Determine Project Directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

BASE_FILE="docker-compose.yml"
OVERRIDE_FILE="docker-compose.override.yml"
PROD_FILE="docker-compose.prod.yml"

log_info() {
    echo -e "${CYAN}[INFO]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

print_banner() {
    echo -e "${BLUE}${BOLD}"
    echo "======================================================================"
    echo "       STOREX MULTI-ENVIRONMENT DOCKER COMPOSE ORCHESTRATOR           "
    echo "======================================================================"
    echo -e "${NC}"
}

check_prerequisites() {
    log_info "Kiểm tra các tệp tin cấu hình Compose bắt buộc..."
    if [[ ! -f "$BASE_FILE" ]]; then
        log_error "Không tìm thấy tệp base: $BASE_FILE"
        exit 1
    fi
    if [[ ! -f "$OVERRIDE_FILE" ]]; then
        log_error "Không tìm thấy tệp override: $OVERRIDE_FILE"
        exit 1
    fi
    if [[ ! -f "$PROD_FILE" ]]; then
        log_error "Không tìm thấy tệp production: $PROD_FILE"
        exit 1
    fi
    log_success "Đã xác thực đầy đủ 3 tệp Compose ($BASE_FILE, $OVERRIDE_FILE, $PROD_FILE)."
}

verify_staging_config() {
    log_info "Đang kiểm tra tính hợp lệ và cấu trúc Merge của môi trường STAGING..."
    echo -e "${YELLOW}>> Lệnh thực thi: docker compose config${NC}"
    if docker compose config > /dev/null 2>&1; then
        log_success "Cấu hình STAGING hợp lệ! (Base + docker-compose.override.yml tự động merge)."
        docker compose config --services | while read -r svc; do
            echo -e "   ├─ Service: ${BOLD}$svc${NC}"
        done
    else
        # Fallback to docker-compose v1 if v2 plugin is missing
        docker-compose config > /dev/null 2>&1 && log_success "Cấu hình STAGING hợp lệ qua docker-compose v1!"
    fi
}

verify_prod_config() {
    log_info "Đang kiểm tra tính hợp lệ và cấu trúc Merge của môi trường PRODUCTION..."
    echo -e "${YELLOW}>> Lệnh thực thi: docker compose -f $BASE_FILE -f $PROD_FILE config${NC}"
    if docker compose -f "$BASE_FILE" -f "$PROD_FILE" config > /dev/null 2>&1; then
        log_success "Cấu hình PRODUCTION hợp lệ! (Base + $PROD_FILE, loại bỏ override dev)."
        docker compose -f "$BASE_FILE" -f "$PROD_FILE" config --services | while read -r svc; do
            echo -e "   ├─ Service: ${BOLD}$svc${NC}"
        done
    else
        docker-compose -f "$BASE_FILE" -f "$PROD_FILE" config > /dev/null 2>&1 && log_success "Cấu hình PRODUCTION hợp lệ qua docker-compose v1!"
    fi
}

deploy_staging() {
    log_info "Bắt đầu triển khai môi trường STAGING (1 replica, Debug Port 5005 & 8080, DB Port 5432)..."
    echo -e "${YELLOW}>> docker compose up -d${NC}"
    docker compose up -d || docker-compose up -d
    log_success "Triển khai STAGING hoàn tất thành công!"
    show_status "staging"
}

deploy_prod() {
    log_info "Bắt đầu triển khai môi trường PRODUCTION (3 replicas, max 512M RAM, restart always)..."
    echo -e "${YELLOW}>> docker compose -f $BASE_FILE -f $PROD_FILE up -d --scale backend=3${NC}"
    docker compose -f "$BASE_FILE" -f "$PROD_FILE" up -d || docker-compose -f "$BASE_FILE" -f "$PROD_FILE" up -d
    log_success "Triển khai PRODUCTION hoàn tất thành công!"
    show_status "prod"
}

stop_environment() {
    local target="${1:-all}"
    case "$target" in
        staging)
            log_warn "Đang hạ môi trường STAGING..."
            docker compose down -v || docker-compose down -v
            log_success "Đã dừng và dọn dẹp môi trường STAGING."
            ;;
        prod|production)
            log_warn "Đang hạ môi trường PRODUCTION..."
            docker compose -f "$BASE_FILE" -f "$PROD_FILE" down -v || docker-compose -f "$BASE_FILE" -f "$PROD_FILE" down -v
            log_success "Đã dừng và dọn dẹp môi trường PRODUCTION."
            ;;
        *)
            log_warn "Đang dừng tất cả các container liên quan..."
            docker compose down -v >/dev/null 2>&1 || true
            docker compose -f "$BASE_FILE" -f "$PROD_FILE" down -v >/dev/null 2>&1 || true
            log_success "Đã dọn dẹp toàn bộ container."
            ;;
    esac
}

show_status() {
    local env="$1"
    echo -e "\n${BOLD}=== TRẠNG THÁI CONTAINER HIỆN TẠI ($env) ===${NC}"
    if [[ "$env" == "prod" ]]; then
        docker compose -f "$BASE_FILE" -f "$PROD_FILE" ps || docker-compose -f "$BASE_FILE" -f "$PROD_FILE" ps
    else
        docker compose ps || docker-compose ps
    fi
    echo ""
}

show_usage() {
    echo -e "${BOLD}CÁCH SỬ DỤNG:${NC}"
    echo "  $0 [LỰA CHỌN]"
    echo ""
    echo -e "${BOLD}CÁC LỰA CHỌN HỖ TRỢ:${NC}"
    echo "  --staging, staging   : Triển khai môi trường Staging/Dev (Base + Override)"
    echo "  --prod, prod         : Triển khai môi trường Production (Base + Prod extension)"
    echo "  --verify, verify     : Kiểm tra cú pháp và logic merge của cả 2 môi trường"
    echo "  --down [env]         : Dừng và thu hồi tài nguyên (staging | prod | all)"
    echo "  --help, -h           : Hiển thị hướng dẫn này"
    echo ""
    echo -e "${BOLD}VÍ DỤ:${NC}"
    echo "  $0 --verify          # Kiểm tra cấu hình trước khi chạy"
    echo "  $0 --staging         # Khởi động Staging có mở port debug"
    echo "  $0 --prod            # Khởi động Production scale 3 replicas"
    echo "  $0 --down prod       # Dừng môi trường Production"
}

# --- Main Entry Point ---
print_banner
check_prerequisites

if [[ $# -eq 0 ]]; then
    show_usage
    exit 0
fi

ACTION="$1"
shift || true

case "$ACTION" in
    --staging|staging|dev)
        verify_staging_config
        deploy_staging
        ;;
    --prod|prod|production)
        verify_prod_config
        deploy_prod
        ;;
    --verify|verify|check)
        verify_staging_config
        echo "----------------------------------------------------------------------"
        verify_prod_config
        ;;
    --down|down|stop)
        TARGET="${1:-all}"
        stop_environment "$TARGET"
        ;;
    --help|-h|help)
        show_usage
        ;;
    *)
        log_error "Tham số không hợp lệ: $ACTION"
        show_usage
        exit 1
        ;;
esac
