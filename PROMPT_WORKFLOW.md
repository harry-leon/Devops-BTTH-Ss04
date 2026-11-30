# 📋 QUY TRÌNH 6 BƯỚC CHUẨN HÓA THỰC HÀNH DEVOPS & LINUX (MASTER WORKFLOW)

> **Tài liệu quy chuẩn thực hành:** Khung phương pháp luận chuẩn hóa dành cho Kỹ sư Quản trị Hệ thống Linux & DevOps Engineer.  
> **Áp dụng cho:** Toàn bộ các bài thực hành Lab (Session 01 -> Session 0X).

---

## 🚀 QUY TRÌNH 6 GIAI ĐOẠN TRIỂN KHAI

### GIAI ĐOẠN 1: PHÂN TÍCH YÊU CẦU ĐỀ BÀI (REQUIREMENTS ANALYSIS)
1. **Mục tiêu cốt lõi (Objective):** Xác định rõ mục tiêu kỹ thuật cần đạt được (ví dụ: thiết kế kiến trúc Docker Compose đa môi trường Staging/Production theo tính năng override và nguyên tắc DRY).
2. **Liệt kê phụ thuộc & công cụ (Dependencies, Packages, Tools):** Docker Engine, Docker Compose v2, StoreX Backend Microservice, PostgreSQL 13, Bash, Git, GitHub CLI.
3. **Làm rõ các ràng buộc kỹ thuật & bảo mật (Constraints & Security):** Cơ chế Least Privilege, cách ly cổng database nội bộ ở Production, giới hạn tài nguyên RAM 512M chống OOM crash, chính sách restart `always`.
4. **Tiêu chí kiểm thử (Verification Commands) & Kết quả mong đợi (Expected Output):** Lệnh kiểm tra cú pháp và cấu trúc merge (`docker-compose -f ... config`), trạng thái 3 replicas backend running.
5. **Danh sách tệp tin nộp bài (Artifacts):** Scripts, Screenshots, Documentation.

---

### GIAI ĐOẠN 2: THỰC THI TRÊN MÔI TRƯỜNG SANDBOX LINUX
1. **Tuần tự & Minh bạch:** Cung cấp lệnh thao tác có chú thích chi tiết cho từng dòng lệnh.
2. **Tự động hóa bằng Shell Script:** Viết script đầy đủ (`#!/bin/bash`, `set -euo pipefail`, đảm bảo tính Idempotent có thể chạy lại nhiều lần mà không gây lỗi).
3. **Cấp quyền thực thi & Kiểm thử an toàn:** Gán quyền `chmod +x` cho kịch bản trước khi vận hành.

---

### GIAI ĐOẠN 3: KIỂM THỬ & CHỤP ẢNH MINH CHỨNG (EVIDENCE)
1. **Chỉ định lệnh kiểm tra:** Đưa ra câu lệnh chính xác cần gõ để kiểm tra (ví dụ: `docker-compose -f docker-compose.yml -f docker-compose.prod.yml ps`).
2. **Mô tả kết quả màn hình:** Mô tả rõ các dòng output thực tế (cả lệnh lẫn log kết quả).
3. **Chuẩn hóa định dạng ảnh:** Đặt tên file ảnh đúng 100% theo yêu cầu đề bài (ví dụ: `production_deploy.png`).

---

### GIAI ĐOẠN 4: SOẠN THẢO TÀI LIỆU HỌC TẬP (README.MD CHUẨN ACADEMIC)
Viết tài liệu `README.md` theo cấu trúc Tài liệu Nghiên cứu & Báo cáo Thực hành Lab:
- Tiêu đề & Thông tin học viên, môn học, môi trường thực nghiệm.
- Bối cảnh thực tế trong môi trường Production/DevOps.
- Phân tích lý thuyết chuyên sâu về kiến trúc hệ thống (Docker Compose Override Mechanism, cgroups v2, Resource Constraints, High Availability Replicas,...).
- Hướng dẫn thực hành từng bước (Step-by-step Lab Steps).
- Toàn văn mã nguồn script tự động hóa và các tệp Compose có chú thích chuyên nghiệp.
- Bảng phân tích kết quả kiểm thử & Nhúng hình ảnh minh chứng.
- Góc mở rộng & Câu hỏi phản biện / phỏng vấn chuyên môn.

---

### GIAI ĐOẠN 5: CHUẨN HÓA CẤU TRÚC THƯ MỤC NỘP BÀI (TỐI GIẢN)
Lưu trữ toàn bộ tệp tin trực tiếp tại thư mục gốc của repository (bỏ qua thư mục `homework` lồng nhau):
```text
.
├── README.md                   # Báo cáo thực hành & tài liệu học tập chuẩn Academic
├── docker-compose.yml          # Base configuration (DRY baseline)
├── docker-compose.override.yml # Staging / Development debug configuration
├── docker-compose.prod.yml     # Production scale & resource limited configuration
├── deploy-env.sh               # Shell script tự động hóa triển khai đa môi trường
├── production_deploy.png       # Ảnh chụp màn hình minh chứng kết quả kiểm thử
├── PROMPT_WORKFLOW.md          # Master Prompt quy trình chuẩn hóa
└── THEORY_KNOWLEDGE.md         # Chuyên đề lý thuyết chuyên sâu
```

---

### GIAI ĐOẠN 6: TỰ ĐỘNG HÓA GIT & XUẤT BẢN LÊN GITHUB
1. **Khởi tạo Git Local:** Nhánh mặc định `master`.
2. **Commit chuẩn mực:** Tuân thủ quy chuẩn Conventional Commits (`feat:`, `docs:`, `chore:`).
3. **Xuất bản qua GitHub CLI (`gh`):**
   ```bash
   gh repo create <Repo-Name> --public --source=. --remote=origin --push
   ```
4. **Bàn giao sản phẩm:** Trả về URL GitHub công khai để nộp bài.
