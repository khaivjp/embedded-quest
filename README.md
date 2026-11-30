# Embedded Quest · TECHCORE Lab

[Chơi trên GitHub Pages](https://khaivjp.github.io/embedded-quest/) · [Bản Windows 64-bit](https://github.com/khaivjp/embedded-quest/releases/latest/download/EmbeddedQuest-Windows.zip)

Phòng thực hành 3D bằng Godot 4.7.2. Đọc yêu cầu tiếng Anh, chọn thang đo và chạm hai điểm trên board, chẩn đoán lỗi GPIO hoặc lỗi nguồn, sửa cấu hình, chạy thử LED rồi chọn báo cáo kỹ thuật. Nhật ký cho phép ghi lại lời giải của bạn. Các hàm C minh họa hành vi của board mô phỏng.

## Chip Quest · Game tiếng Anh

[Chơi Chip Quest](https://khaivjp.github.io/embedded-quest/english/). 18 thuật ngữ có hình minh họa, chia thành ba bộ. Mỗi thẻ có một câu nhận diện và một câu điền từ. Các thẻ dùng gợi ý hoặc trả lời sai được đưa vào bộ ôn. Mã nguồn web nằm trong thư mục `english/`; có thể mở trực tiếp `english/index.html`.

## Chơi và lưu

Dùng WASD để đi trong xưởng, nhấn E hoặc chạm để đi đến bàn. Trên bàn, chạm núm xoay hoặc nút V DC để chọn thang, chọn que rồi chạm điểm đo. Kéo để xoay góc nhìn. Chọn **Menu → Nhật ký** để ghi chú. Save cũ từ v0.1.1 tiếp tục ở bàn đo, có thể chọn **Menu → Về xưởng**.

**Sổ tay đo** mở năm bài thực hành với sơ đồ mắc, hướng dẫn tiếng Việt, từ vựng tiếng Anh và bộ mẫu thay đổi theo cách mắc. Ghi kết quả để lưu bài đã đạt.

| Phép đo | Bộ mẫu và điều kiện hoàn thành |
|---|---|
| Điện áp DC | Bật nguồn mẫu, chọn V DC, đo TP1 so với GND và đối chiếu khi đảo que. |
| Điện trở | Tắt nguồn và đo riêng R1. So sánh khi còn một nhánh song song. |
| Thông mạch | Tắt nguồn, chọn còi, kiểm tra hai đầu jumper. So sánh với dây đứt. |
| Diode | Tắt nguồn, chọn diode, ghi cả chiều thuận và chiều ngược của diode silicon. |
| Dòng DC | Ngắt nguồn, chọn cổng mA và mắc nối tiếp với tải rồi cấp nguồn. Bộ mẫu chặn cách mắc ngang nguồn. |

Nguồn tham khảo cho sổ tay: [Fluke – đo DC](https://www.fluke.com/en-us/learn/blog/digital-multimeters/how-to-measure-dc-voltage-with-a-digital-multimeter), [đo điện trở](https://www.fluke.com/en-us/learn/blog/digital-multimeters/how-to-measure-resistance), [thông mạch](https://www.fluke.com/en-us/learn/blog/electrical/what-is-continuity), [diode](https://www.fluke.com/en/learn/blog/digital-multimeters/how-to-test-diodes) và [hướng dẫn mắc ampe kế](https://assets.fluke.com/manuals/18b_____umeng0100.pdf).

 Sau mỗi thao tác và khi nhập ghi chú, game lưu trạng thái vào hai tệp JSON luân phiên. Khi mở lại, game chọn bản hợp lệ mới nhất. Trên Windows, save nằm trong `%APPDATA%/EmbeddedQuest`. Bản web ghi checkpoint ngay vào localStorage và dùng IndexedDB của trình duyệt trên cùng địa chỉ. Nếu tab khác vừa lưu, game yêu cầu tải lại để tránh ghi đè. Xóa dữ liệu trang sẽ xóa tiến trình.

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
