# Bài làm DevOps – ShopLite

Họ tên: Lê Đông
Mã sinh viên:
Lớp: K24
Repository: https://github.com/ptitvn/ktr_dgnl_buoi28-11-26_devOps

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | Khi chạy `docker compose -f junior/docker-compose.yml up -d`, báo lỗi xung đột cổng `Bind for 0.0.0.0:8080 failed: port is already allocated`. | Cả 2 dịch vụ `app` (`"8080:8080"`) và `proxy` (`"8080:80"`) đều mở cổng `8080` trên máy host. | Xoá cấu hình `ports: - "8080:8080"` ở dịch vụ `app`, chỉ để duy nhất `proxy` mở cổng `8080:80` ra máy host. | `docker compose -f junior/docker-compose.yml up -d` và `docker compose -f junior/docker-compose.yml ps` |
| 2 | Dịch vụ `db` khởi động lỗi (`POSTGRES_PASSWORD is not specified`) hoặc `app` báo lỗi xác thực mật khẩu khi xem `docker compose -f junior/docker-compose.yml logs db app`. | Trong `junior/.env.example` đặt biến là `DB_PASSWORD`, nhưng trong `junior/docker-compose.yml` dịch vụ `db` lại truyền `POSTGRES_PASSWORD: ${DB_PASS}` (sai tên biến môi trường). | Sửa `POSTGRES_PASSWORD: ${DB_PASS}` thành `POSTGRES_PASSWORD: ${DB_PASSWORD}` ở dịch vụ `db`. | `docker compose -f junior/docker-compose.yml logs db` |
| 3 | Dịch vụ `app` crash, xem log `docker compose -f junior/docker-compose.yml logs app` thấy lỗi `Connection to localhost:5432 refused`. | Trong `junior/docker-compose.yml`, biến môi trường của `app` đặt `DB_HOST: localhost` (trỏ vào chính container `app` thay vì container `db`). | Đổi `DB_HOST: localhost` thành `DB_HOST: db` trong `environment` của dịch vụ `app`. | `docker compose -f junior/docker-compose.yml logs app` |
| 4 | Gọi qua proxy `curl http://localhost:8080/api/products` trả về lỗi `502 Bad Gateway` (log `proxy` báo `connect() failed (111: Connection refused) while connecting to upstream http://app:8081`). | Tệp `junior/nginx/default.conf` cấu hình `proxy_pass http://app:8081;` trong khi ứng dụng Spring Boot trong container `app` lắng nghe ở cổng `8080`. | Sửa `proxy_pass http://app:8081;` thành `proxy_pass http://app:8080;` trong `junior/nginx/default.conf`. | `curl -i http://localhost:8080/api/products` và `curl http://localhost:8080/actuator/health` |
| 5 | Khi chạy lần đầu trên volume trống, `app` khởi động trước khi PostgreSQL kịp nhận kết nối dẫn tới lỗi kết nối và phải restart; các container chưa có trạng thái `healthy`. | `depends_on: - db` mặc định chỉ chờ container `db` start chứ chưa chờ PostgreSQL sẵn sàng thật sự; chưa khai báo `healthcheck`. | Thêm `healthcheck` cho `db` (`pg_isready -U shoplite -d shoplite`) và `app` (`wget --spider http://localhost:8080/actuator/health`), sửa `depends_on` của `app` sang `condition: service_healthy`, thêm `restart: unless-stopped` và `mem_limit: 512m`. | `docker compose -f junior/docker-compose.yml down -v && docker compose -f junior/docker-compose.yml up -d && docker compose -f junior/docker-compose.yml ps` |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Sai phiên bản Java (`java-version: '11'`)**: Dự án Spring Boot 3.3.5 cấu hình Java Toolchain 17 trong `app/build.gradle`. Đã sửa `java-version: '11'` thành `java-version: '17'` và thêm `cache: gradle`.
2. **Sai thư mục chạy lệnh `./gradlew test`**: Tệp `gradlew` nằm trong thư mục `app/` chứ không phải thư mục gốc, dẫn đến lỗi `No such file or directory`. Đã thêm `working-directory: app` và `chmod +x gradlew` ở bước `Test`.
3. **Lỗi xác thực khi đăng nhập GHCR (`secrets.GHCR_TOKEN`) và thiếu quyền `packages: write`**: Repository không có secret `GHCR_TOKEN` và token mặc định thiếu quyền ghi package. Đã thêm `permissions: contents: read, packages: write` ở workflow và đổi `password: ${{ secrets.GHCR_TOKEN }}` thành `password: ${{ secrets.GITHUB_TOKEN }}`.
4. **Sai Docker build context (`context: .`)**: `Dockerfile` nằm trong thư mục `./app` nên `context: .` không tìm thấy `app/Dockerfile`. Đã sửa `context: .` thành `context: ./app`.
5. **Bổ sung tính năng nâng cao (4.3.4c, 4.3.4d)**: Chuyển tên chủ sở hữu repo sang chữ thường, gắn thêm tag `latest` bên cạnh tag `${{ github.ref_name }}`, và truyền `build-args: APP_VERSION=${{ github.ref_name }}` vào `Dockerfile` để endpoint `GET /api/version` trả đúng tên tag phát hành.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Phân tích nguyên nhân hệ thống trong `junior/docker-compose.yml` và `junior/nginx/default.conf` không khởi động được và báo lỗi khi gọi qua cổng 8080. | AI chỉ ra 4 lỗi cấu hình: trùng cổng host 8080 giữa `app` và `proxy`, sai tên biến `${DB_PASS}` so với `DB_PASSWORD` trong `.env.example`, sai `DB_HOST: localhost` trong container `app`, và sai cổng `proxy_pass http://app:8081` trong `default.conf`. | **Giữ toàn bộ**, vì khi đối chiếu với `junior/.env.example` và `app/src/main/resources/application.properties` (chạy cổng 8080), các nguyên nhân hoàn toàn chính xác. |
| 2 | Cách cấu hình `healthcheck` cho PostgreSQL và Spring Boot trên image `eclipse-temurin:17-jre-alpine` để `app` chờ `db` sẵn sàng thật sự mà không bị restart lần nào. | AI gợi ý dùng `pg_isready` cho `db`, dùng `curl -f http://localhost:8080/actuator/health` cho `app`, và dùng `depends_on: db: condition: service_healthy`. | **Giữ** cấu hình `pg_isready` và `condition: service_healthy`, nhưng **sửa** lệnh healthcheck của `app` từ `curl` sang `wget --no-verbose --tries=1 --spider http://localhost:8080/actuator/health || exit 1` vì image `eclipse-temurin:17-jre-alpine` có sẵn `wget` (BusyBox) chứ không cài sẵn `curl`. |
| 3 | Kiểm tra nguyên nhân workflow `.github/workflows/release.yml` bị lỗi khi push tag `release-*` và cách để `/api/version` trả về đúng tên tag. | AI gợi ý đổi `java-version` từ `11` sang `17`, thêm `working-directory: app` cho bước Test, cấp `permissions: packages: write`, dùng `secrets.GITHUB_TOKEN`, đổi `context: ./app`, thêm tag `latest` và truyền `build-args: APP_VERSION=${{ github.ref_name }}`. | **Giữ và bổ sung** thêm bước chuyển `github.repository_owner` về chữ thường (`tr '[:upper:]' '[:lower:]'`) để đảm bảo tuân thủ quy định tên image chữ thường của `ghcr.io`. |
