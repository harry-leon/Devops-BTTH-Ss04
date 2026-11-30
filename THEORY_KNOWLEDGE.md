# 🔬 CHUYÊN ĐỀ LÝ THUYẾT CHUYÊN SÂU: KIẾN TRÚC TRIỂN KHAI ĐA MÔI TRƯỜNG & QUẢN TRỊ TÀI NGUYÊN DOCKER COMPOSE

> **Tài liệu học tập & Nghiên cứu Kỹ thuật Hệ thống Linux / DevOps**  
> **Tác giả:** Hà Thúc Quốc Hùng  
> **Chuyên đề:** Kiến trúc Docker Compose Overrides, Nguyên tắc DRY, Linux cgroups v2 Resource Constraints & High Availability

---

## 📑 MỤC LỤC
1. [Bản Chất & Cơ Chế Hợp Nhất (Merging Strategy) Của Docker Compose](#1-bản-chất--cơ-chế-hợp-nhất-merging-strategy-của-docker-compose)
2. [Nguyên Tắc DRY (Don't Repeat Yourself) Trong Infrastructure as Code](#2-nguyên-tắc-dry-dont-repeat-yourself-trong-infrastructure-as-code)
3. [Cơ Chế Quản Lý Tài Nguyên & Linux cgroups v2 (Memory & CPU Constraints)](#3-cơ-chế-quản-lý-tài-nguyên--linux-cgroups-v2-memory--cpu-constraints)
4. [Tính Sẵn Sàng Cao (High Availability) & Chiến Lược Scale Replicas](#4-tính-sẵn-sàng-cao-high-availability--chiến-lược-scale-replicas)
5. [Chính Sách Khởi Động Lại (Restart Policies) Trong Môi Trường Vận Hành](#5-chính-sách-khởi-động-lại-restart-policies-trong-môi-trường-vận-hành)
6. [Bảo Mật Mạng Container & Nguyên Tắc Phân Quyền Tối Thiểu (Least Privilege)](#6-bảo-mật-mạng-container--nguyên-tắc-phân-quyền-tối-thiểu-least-privilege)

---

## 1. Bản Chất & Cơ Chế Hợp Nhất (Merging Strategy) Của Docker Compose

### 1.1. Luồng nạp tệp mặc định (Default Loading Flow)
Trong quy chuẩn của Docker Compose Specification, khi người dùng thực thi lệnh `docker compose up` hoặc `docker compose config` **mà không cung cấp bất kỳ cờ `-f` nào**, Docker Engine sẽ tự động nạp hai tệp tin theo thứ tự kế thừa:
1. `docker-compose.yml` (Base configuration)
2. `docker-compose.override.yml` (Tự động nạp và ghi đè lên base)

```
┌─────────────────────────────────┐
│       docker-compose.yml        │  ◄── Định nghĩa nền tảng (Base)
└────────────────┬────────────────┘
                 │ (Merge tự động khi không có cờ -f)
                 ▼
┌─────────────────────────────────┐
│   docker-compose.override.yml   │  ◄── Ghi đè cấu hình Dev / Staging / Debug
└────────────────┬────────────────┘
                 ▼
┌─────────────────────────────────┐
│     Hợp nhất cấu hình cuối      │  ──► Khởi tạo môi trường Local/Staging
└─────────────────────────────────┘
```

### 1.2. Cơ chế nạp nhiều tệp tường minh với cờ `-f`
Khi triển khai lên Production, kỹ sư DevOps bắt buộc phải chỉ định rõ danh sách tệp cần hợp nhất:
```bash
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```
> [!IMPORTANT]
> **Quy tắc cô lập sống còn:** Khi ít nhất một cờ `-f` được truyền vào câu lệnh, Docker Compose **sẽ hoàn toàn bỏ qua** tệp `docker-compose.override.yml`. Điều này đảm bảo 100% các cấu hình nhạy cảm dành riêng cho phát triển (mở port debug JVM 5005, log level verbose, reload watcher) **không bao giờ bị vô tình lọt vào môi trường Production**.

### 1.3. Quy tắc hợp nhất dữ liệu (Merging Rules)
Docker Compose áp dụng các quy tắc khác nhau tùy theo kiểu dữ liệu của thuộc tính:

| Kiểu dữ liệu | Hành vi hợp nhất | Ví dụ cụ thể |
| :--- | :--- | :--- |
| **Giá trị vô hướng (Scalar)** | Tệp nạp sau **thay thế hoàn toàn** tệp trước | `image`, `restart`, `container_name` |
| **Mảng / Danh sách (Lists)** | Tệp nạp sau **nối tiếp (concatenate)** hoặc ghi đè | `ports`, `volumes`, `expose` |
| **Bản đồ / Ánh xạ (Dictionaries)** | Hợp nhất đệ quy (Deep merge) theo từng key | `environment`, `labels`, `deploy.resources` |

Ví dụ với biến môi trường `environment`:
- Trong `docker-compose.yml`: `ENV: dev`, `APP_NAME: storex`
- Trong `docker-compose.prod.yml`: `ENV: production`, `LOG_LEVEL: INFO`
- **Kết quả sau khi hợp nhất:** `ENV: production` (bị ghi đè), `APP_NAME: storex` (kế thừa từ base), `LOG_LEVEL: INFO` (bổ sung mới).

---

## 2. Nguyên Tắc DRY (Don't Repeat Yourself) Trong Infrastructure as Code

### 2.1. Nguy cơ từ sự trôi dạt cấu hình (Configuration Drift)
Nếu nhóm vận hành duy trì hai tệp độc lập hoàn toàn (`docker-compose-dev.yml` và `docker-compose-prod.yml`):
- Khi cập nhật phiên bản PostgreSQL từ `13` lên `13.14` hoặc đổi tên database volume, lập trình viên thường chỉ sửa file Dev mà quên sửa file Prod (hoặc ngược lại).
- Hậu quả: Ứng dụng chạy hoàn hảo trên Staging nhưng gặp lỗi phiên bản không tương thích (`schema mismatch`, thiếu driver) ngay khi đẩy lên Production.

### 2.2. Kiến trúc 3 tầng chuẩn hóa của StoreX
Kiến trúc tách tệp giải quyết triệt để bài toán Configuration Drift:
- **`docker-compose.yml` (Single Source of Truth):** Nơi duy nhất định nghĩa tên dịch vụ (`backend`, `postgres`), phiên bản image chuẩn (`storex-backend:v4`, `postgres:13`), cấu trúc bridge network nội bộ và ổ lưu trữ bền vững (`postgres_data`).
- **`docker-compose.override.yml`:** Chỉ chứa phần delta dành riêng cho Staging (ánh xạ cổng host để debug, 1 replica tiết kiệm RAM).
- **`docker-compose.prod.yml`:** Chỉ chứa phần delta dành riêng cho Production (scale 3 replicas, giới hạn 512M RAM, chính sách restart `always`).

---

## 3. Cơ Chế Quản Lý Tài Nguyên & Linux cgroups v2 (Memory & CPU Constraints)

### 3.1. Hiểm họa Out-Of-Memory (OOM) Killer trong Linux
Khi một container backend bị rò rỉ bộ nhớ (Memory Leak do JDBC connection pool không đóng hoặc JVM heap phình to):
- Nếu container **không bị giới hạn tài nguyên**, nó sẽ ngốn toàn bộ dung lượng RAM vật lý của máy chủ.
- Khi dung lượng RAM chạm ngưỡng 0, cơ chế **OOM Killer** của Linux Kernel (`mm/oom_kill.c`) sẽ được kích hoạt để cứu hệ điều hành.
- Thuật toán OOM Killer tính toán điểm `oom_score` và có thể **tiêu diệt nhầm** tiến trình quan trọng nhất là PostgreSQL Database Engine hoặc Docker Daemon, dẫn đến thảm họa sập toàn bộ hệ sinh thái (Total Service Outage).

```
┌────────────────────────────────────────────────────────────────────────┐
│                        LINUX KERNEL MEMORY SPACE                       │
│                                                                        │
│   ┌─────────────────────────────┐        ┌─────────────────────────┐   │
│   │  Backend Container (Leak)   │        │   PostgreSQL Engine     │   │
│   │  RAM usage: 98% (No limits) │        │   RAM: 512MB            │   │
│   └──────────────┬──────────────┘        └────────────┬────────────┘   │
│                  │ (Cạn kiệt bộ nhớ máy chủ)          │                │
│                  ▼                                    │                │
│     ┌────────────────────────┐                        │                │
│     │   LINUX OOM KILLER     ├────────────────────────┘                │
│     │   (Kernel Emergency)   │ ──► [SIGKILL 9] Bắn hạ nhầm Database!   │
│     └────────────────────────┘                                         │
└────────────────────────────────────────────────────────────────────────┘
```

### 3.2. Cơ chế hiện thực hóa qua cgroups v2
Khi cấu hình trong Compose:
```yaml
deploy:
  resources:
    limits:
      cpus: '1.0'
      memory: 512M
    reservations:
      cpus: '0.25'
      memory: 256M
```
Linux Kernel sẽ chuyển đổi các chỉ số này sang hệ thống tệp điều khiển ảo **Control Groups v2 (`/sys/fs/cgroup/`)**:

| Chỉ số Compose | cgroups v2 Interface | Cơ chế hoạt động của Linux Kernel |
| :--- | :--- | :--- |
| **`limits.memory: 512M`** | `memory.max = 536870912` | Đặt ngưỡng trần cứng. Nếu container vượt quá 512MB, kernel **chỉ tiêu diệt duy nhất container đó** (Exit Code 137), bảo vệ tuyệt đối máy chủ và các container khác. |
| **`reservations.memory: 256M`** | `memory.low = 268435456` | Đảm bảo kernel không bao giờ thu hồi bộ nhớ dưới 256MB này khi hệ thống bị áp lực RAM. |
| **`limits.cpus: '1.0'`** | `cpu.max = 100000 100000` | Sử dụng bộ lập lịch CFS (Completely Fair Scheduler). Cho phép container sử dụng tối đa 100ms thời gian tính toán trên mỗi chu kỳ 100ms (tương đương 1 CPU Core). |

---

## 4. Tính Sẵn Sàng Cao (High Availability) & Chiến Lược Scale Replicas

### 4.1. Kiến trúc phân tán 3 Replicas
Trong môi trường Production, ứng dụng thương mại điện tử StoreX phải chịu lưu lượng truy cập biến động liên tục:
- **Cân bằng tải (Load Balancing):** Phân chia lưu lượng người dùng đến 3 phiên bản backend khác nhau.
- **Dung lỗi (Fault Tolerance):** Nếu 1 replica gặp lỗi phần mềm và bị crash, 2 replica còn lại vẫn tiếp tục phục vụ 100% người dùng mà không tạo ra thời gian chết (Zero-downtime).
- **Rolling Update:** Khả năng cập nhật phiên bản mới lần lượt từng container mà không cần dừng toàn bộ dịch vụ.

### 4.2. Bài toán xung đột cổng (Port Binding Collision) khi Scale
Một sai lầm phổ biến của người mới học là viết trong file Production:
```yaml
ports:
  - "8080:8080"
deploy:
  replicas: 3
```
Khi chạy lệnh này, container đầu tiên sẽ chiếm cổng `8080` trên máy Host. Container thứ hai và thứ ba khi khởi động sẽ lập tức báo lỗi:
`Error response from daemon: driver failed programming external connectivity: Bind for 0.0.0.0:8080 failed: port is already allocated`.

**Giải pháp chuẩn kiến trúc Enterprise:**
1. Chạy trên Docker Swarm Mode / Kubernetes với cơ chế **Routing Mesh** tự động phân phối gói tin qua Virtual IP.
2. Trên Docker Compose đơn máy: Ánh xạ cổng thông qua một Reverse Proxy (như Nginx, HAProxy, Traefik) làm gateway phía trước, hoặc chỉ định dải port động.

---

## 5. Chính Sách Khởi Động Lại (Restart Policies) Trong Môi Trường Vận Hành

| Chính sách | Môi trường phù hợp | Hành vi khi tiến trình thoát | Hành vi khi máy chủ Reboot |
| :--- | :---: | :--- | :--- |
| **`no`** | Batch Jobs, Tests | Không bao giờ khởi động lại | Giữ nguyên trạng thái dừng |
| **`on-failure`** | Staging, Debug | Chỉ restart nếu mã thoát khác 0 (`exit code != 0`) | Không tự chạy khi server reboot |
| **`always`** | **Production** | Luôn luôn restart bất kể exit code nào | **Tự động khởi động lại ngay khi Docker Daemon chạy** |
| **`unless-stopped`** | Server nội bộ | Tương tự always, trừ khi quản trị viên chủ động gõ lệnh `docker stop` | Tự chạy khi reboot nếu trước đó đang bật |

> [!TIP]
> Đối với StoreX Backend và PostgreSQL ở Production, `restart: always` là bắt buộc để đảm bảo thời gian phục hồi dịch vụ (MTTR - Mean Time To Recovery) là tối thiểu nhất khi xảy ra sự cố phần cứng hoặc kernel panic.

---

## 6. Bảo Mật Mạng Container & Nguyên Tắc Phân Quyền Tối Thiểu (Least Privilege)

### 6.1. Cô lập cơ sở dữ liệu ở tầng mạng (Network Isolation)
- Ở môi trường **Staging/Dev**: Việc ánh xạ cổng `5432:5432` là chấp nhận được để phục vụ lập trình viên kết nối công cụ GUI (DBeaver, DataGrip, pgAdmin) để debug dữ liệu.
- Ở môi trường **Production**: Việc publish cổng `5432` ra bên ngoài là một **lỗ hổng bảo mật nghiêm trọng** (Critical Security Vulnerability), khiến database hứng chịu các cuộc tấn công Brute-force mật khẩu và khai thác zero-day qua Internet.
- **Giải pháp:** Trong `docker-compose.prod.yml`, thuộc tính `ports` của `postgres` bị loại bỏ hoàn toàn. Backend và Database chỉ giao tiếp thông qua mạng ảo nội bộ `storex-network`. Chỉ có container backend mới có khả năng kết nối tới `postgres:5432` thông qua cơ chế Docker DNS nội bộ.
