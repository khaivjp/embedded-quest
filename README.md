# Embedded Quest · TECHCORE Lab

[Chơi trên GitHub Pages](https://khaivjp.github.io/embedded-quest/) · [Bản Windows 64-bit](https://github.com/khaivjp/embedded-quest/releases/latest/download/EmbeddedQuest-Windows.zip)

Phòng thực hành 3D bằng Godot 4.7.2. Đọc yêu cầu tiếng Anh, chọn thang đo và chạm hai điểm trên board, chẩn đoán lỗi GPIO hoặc lỗi nguồn, sửa cấu hình, chạy thử LED rồi chọn báo cáo kỹ thuật. Nhật ký cho phép ghi lại lời giải của bạn. Các hàm C minh họa hành vi của board mô phỏng.

## Chơi và lưu

Dùng chuột hoặc chạm trực tiếp vào nhãn điểm đo. Ở màn hình dọc, cuộn bảng nhiệm vụ để đọc nhật ký. Sau mỗi thao tác và khi nhập ghi chú, game lưu trạng thái vào hai tệp JSON luân phiên. Khi mở lại, game chọn bản hợp lệ mới nhất. Trên Windows, save nằm trong `%APPDATA%/EmbeddedQuest`. Bản web ghi checkpoint ngay vào localStorage và dùng IndexedDB của trình duyệt trên cùng địa chỉ. Nếu tab khác vừa lưu, game yêu cầu tải lại để tránh ghi đè. Xóa dữ liệu trang sẽ xóa tiến trình.

Nút **Hồ sơ** hiển thị kết quả và ghi chú các ca đã hoàn tất. Để chuyển máy, mở **Dữ liệu**, chọn toàn bộ mã và sao chép. Trên máy mới, dán mã tại cùng cửa sổ, bấm **Nhập tiến trình** rồi xác nhận. Nếu trình duyệt chỉ cho lưu tạm, game hiển thị thông báo ở cuối màn hình.

## Chạy từ mã nguồn

Mở `eq/project.godot` bằng Godot 4.7.2 và nhấn F6 trong scene Bench hoặc F5. Cài export templates trùng phiên bản để xuất bản. Chạy tại thư mục gốc trên Linux:

```sh
mkdir -p dist/web dist/windows
godot --headless --editor --path eq --import
python3 qa/run.py
godot --headless --path eq --export-release Web
godot --headless --path eq --export-release "Windows Desktop"
python3 scripts/prepare_web.py
python3 -m http.server --directory dist/web
```

Mở localhost:8000 để chơi bản web. Phát hành qua HTTPS để kích hoạt chức năng PWA. Windows chỉ cần giải nén rồi chạy EmbeddedQuest.exe.

## Kiểm thử và phát hành

`qa/run.py` tạo thư mục save tạm và chạy từng phiên Godot độc lập. Các ca kiểm tra bao gồm hai nhánh nhiệm vụ, thao tác sai, ghi chú, nhập tiến trình, giữ lịch sử và khôi phục save hỏng. `qa/web.py` dùng Playwright để thao tác với canvas bằng chuột và cảm ứng giả lập, đóng trình duyệt rồi mở lại cùng hồ sơ khi ngắt mạng. Cài Python Playwright và Chromium, đặt CHROME_BIN nếu dùng trình duyệt có sẵn.

GitHub Actions build từ mã nguồn, chạy kiểm thử trên Linux và Windows, sau đó triển khai GitHub Pages. Repository dùng Settings → Pages → Source → GitHub Actions.
