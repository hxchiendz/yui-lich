# Yui Lịch — app quản lý và tạo lịch (Flutter, Android)

Bài môn Lập trình trên thiết bị di động. Sinh viên: Hà Xuân Chiến, MSSV 2380612351. Trả lời và viết giao diện bằng tiếng Việt.

Sinh viên phải tự giải thích được code trước lớp. Ưu tiên code ngắn, dễ đọc, bám lesson hơn là kiến trúc cầu kỳ.

## Có sẵn, đừng làm lại
- `lib/config.dart`: URL, khóa công khai Supabase, cờ `demoMode`.
- `supabase/schema.sql`: 4 bảng + RLS, **đã áp dụng** lên Supabase. Không đổi schema, không tắt RLS, không xin khóa secret. Thấy cần đổi thì ghi vào `KET_QUA.md`.
- `assets/`: `yui.png`, `mist.jpg`, `dusk.jpg`, `fonts/Roboto-*.ttf` (Regular, Medium 500, Bold 700).
- `tham_khao/`: code app Yui gốc. Chỉ đọc để lấy phong cách giao diện và cách tính. Không import, không sửa. Phần native, server Python, AI và đọc thông báo điện thoại không mang sang.

## Kỹ thuật được dùng
Theo lesson của thầy:
- Lesson 2: class, enum, List, switch, hàm.
- Lesson 3: abstract class, kế thừa, mixin, null safety, async/await, Future.
- Lesson 4: Container, Row, Column, Stack, Text, Image, Button, Icon.
- Lesson 5: StatelessWidget, StatefulWidget, setState, vòng đời, `Navigator.push` / `pop`.
- Lesson 6: assets trong pubspec, tương tác chạm.

State chỉ dùng `setState` và truyền callback. Không Provider, Riverpod, Bloc, GetX, go_router, code generation.
Thư viện ngoài chỉ gồm `supabase_flutter`, `flutter_local_notifications`, `timezone`, `flutter_localizations` (SDK), `image_picker` (đợt 6), `file_selector` (đợt 7); đợt 3 thêm `lottie`, `dio`, `json_annotation`. Muốn thêm thì phải nêu lý do trong `KET_QUA.md`.
Đầu mỗi file trong `lib/` có 1–3 dòng chú thích: file làm gì, dùng kiến thức Lesson nào.

## Cấu trúc
Chi tiết, kèm sơ đồ và mô tả từng file: `SO_DO_DO_AN.md`. Mỗi chức năng một thư mục.
```
lib/
  main.dart, config.dart
  chung/          ui, theme, yui_lottie, yui_face, home_screen (khung 4 tab)
  du_lieu/        app_store (abstract), memory_store, supabase_store, memory_base, fetch_all
  chuc_nang/
    a_tai_khoan/  recovery_link; models/profile; data/profile_data, profile_memory;
                  screens/login, signup, reset_password, auth_background, password_field
    b_lich/       holidays, reminders, yui_says; models/schedule_item, holiday;
                  data/schedules_data, schedules_memory;
                  screens/calendar, month_strip, now_card, day_timeline, schedule_form, search
    c_nho_yui/    assistant, quick_pick, image_pick; screens/assistant_screen, quick_pick_bar
    d_bai_tap/    models/task_item; data/tasks_data, tasks_memory; screens/tasks_screen, task_form
    e_diem_danh/  models/attendance; data/attendance_data, attendance_memory;
                  screens/attendance_buttons, attendance_screen
    f_thong_ke/   models/week_stats; data/stats_data, stats_memory; screens/stats_screen
    g_cong_viec/  eta; models/work_case; data/cases_data, cases_memory; screens/work_screen, case_detail_screen
    h_cai_dat/    backup; models/user_settings; data/settings_data, settings_memory; screens/settings_screen
test/             chuc_nang/ (chia như lib), chung/, test_helpers.dart
```

## Chức năng

### 1. Đăng nhập
- Email + mật khẩu qua Supabase Auth, có Đăng ký và Đăng xuất, giữ phiên khi mở lại app.
- Đăng ký xong mà chưa có session thì báo người dùng mở email xác nhận rồi đăng nhập. Lỗi hiện bằng tiếng Việt dễ hiểu.
- `--dart-define=DEMO=true`: bỏ qua đăng nhập, dùng `MemoryStore` có sẵn dữ liệu mẫu quanh ngày hôm nay.

### 2. Lịch (tab 1)
- Giống Yui: hàng tháng + hai mũi tên đổi tuần + nút Hôm nay; 7 ô ngày T2→CN có chấm khi có lịch; thẻ "Tiếp theo" có hình Yui; trục thời gian trong ngày. Chạm tên tháng để nhảy tới ngày khác.
- Nút nổi "+" mở màn thêm lịch. Chạm một mục để sửa, có nút xóa và hỏi lại trước khi xóa.
- Form: loại (Lịch học, Lịch thi, Ca làm, Cá nhân), tên, phòng/địa điểm, ngày, giờ bắt đầu, giờ kết thúc, ghi chú, nhắc trước (Không, đúng giờ, 5, 15, 30, 60 phút), lặp hằng tuần 1–52 tuần (chỉ khi thêm mới, tạo từng dòng riêng).
- Giờ kết thúc nhỏ hơn giờ bắt đầu nghĩa là sang hôm sau (ca 21:00–06:00), form ghi rõ "Kết thúc hôm sau". Mục xếp theo ngày bắt đầu. Hai giờ bằng nhau thì báo lỗi.
- Trùng giờ với mục khác: nêu tên mục bị trùng, hỏi có lưu không. Khi lặp tuần phải kiểm tra mọi tuần. Mục đang sửa không tự trùng với chính nó.
- Lịch học và thi có nút điền nhanh theo tiết: 1-3, 4-6, 7-9, 7-11, 10-12. Giờ đặt trong một `const` duy nhất, kèm chú thích "giờ tham khảo, kiểm tra lại với lịch của trường": 1-3 06:45–09:00, 4-6 09:20–11:35, 7-9 12:30–14:45, 7-11 12:30–16:35, 10-12 15:05–17:20. Điền xong vẫn sửa tay được.

### 3. Nhắc lịch
- Đặt trước bằng `flutter_local_notifications`, vẫn báo khi app đã đóng. Xin quyền thông báo trên Android 13+. Sửa hoặc xóa lịch, đóng vụ, đăng xuất thì hủy nhắc tương ứng.
- Đây là app lịch nên dùng `USE_EXACT_ALARM` (và `SCHEDULE_EXACT_ALARM` với `maxSdkVersion="32"`). Không được phép đặt giờ chính xác thì lùi về chế độ inexact, không để crash.
- Cấu hình Android đầy đủ: desugaring, quyền INTERNET, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, các receiver của plugin.
- Android giới hạn số alarm: chỉ đặt 60 mốc gần nhất, đặt lại mỗi lần tải dữ liệu.

### 4. Công việc (tab 2)
- Danh sách vụ: lọc Đang mở / Đã đóng. Chấm đỏ là chưa xem, vàng là đang xử lý, xanh là đã đóng. Huy hiệu số vụ đang mở trên tab. Vụ có từ khóa ưu tiên (xem regex `priority` trong `tham_khao/main.dart`) có nhãn "Ưu tiên".
- Tạo vụ: tên tài xế, nguồn (Quo hoặc Google Chat), nội dung dán tay (tối đa 6000 ký tự).
- Chi tiết vụ: danh sách tin, thêm tin, sửa tóm tắt và người phụ trách, nộp report (ghi giờ lần đầu, bấm lại không ghi đè), đóng vụ, mở lại, xóa. Nộp report và đóng vụ là hai việc độc lập.
- Tin có "ETA in 25 minutes" hoặc "ETA 18:30" / "ETA 6:30 PM" thì đề xuất giờ để người dùng duyệt trước khi đặt nhắc. Giờ đã qua trong ngày thì hiểu là hôm sau. Có ghi múi giờ khác (PT, CT, ET, UTC) thì không tự đoán, để người dùng chọn giờ. Đóng vụ thì xóa ETA.

### 5. Giao diện
- Sáng / tối / theo hệ thống; 4 màu chủ đạo và 2 ảnh nền như Yui. Lưu vào `user_settings`, mở lại vẫn còn.
- Phải đọc rõ ở cả sáng và tối, không tràn khung ở bề rộng 360, kể cả tên dài và cỡ chữ hệ thống lớn.

## Dữ liệu
- Lưu UTC (`toUtc().toIso8601String()`), hiện giờ địa phương (`toLocal()`).
- Không gửi `user_id` khi insert, database tự điền. `user_settings` dùng upsert; kiểm tra rằng upsert này chạy thật.
- Mọi thao tác mạng có trạng thái đang tải, và báo lỗi tiếng Việt kèm nút Thử lại. Lưu thất bại không được làm mất nội dung đang nhập. Sau `await` phải kiểm tra `mounted`.

## Plugin và skill
Xem `SKILLS.md`. Cái nào máy chưa cài thì bỏ qua và ghi lại, đừng dừng vì nó.

## Quy tắc
- Chỉ làm trong thư mục này. Không `git push`, không gửi dữ liệu đi nơi khác.
- Không gõ, lưu hoặc ghi ra mật khẩu. Cần đăng nhập thật thì nhờ Chiến gõ trên máy ảo.
- Đừng báo "xong" cho việc chưa chạy thử. Chưa kiểm tra được thì ghi là chưa.

## Sau mỗi lần sửa (luôn làm)
- Giữ đúng cấu trúc thư mục ở `SO_DO_DO_AN.md`. File mới đặt đúng thư mục chức năng; file đã sai chỗ thì chuyển và sửa import (không đổi logic khi chuyển).
- Cập nhật sơ đồ trong `SO_DO_DO_AN.md` nếu cây thư mục đổi, và ghi một mục vào đầu `THAY_DOI.md`: ngày, file thêm / sửa / chuyển, mỗi file 1 dòng lý do. Chiến dùng file này để review code.

## Xong khi
1. `flutter analyze` không có lỗi và cảnh báo.
2. `flutter test` qua: tính trùng giờ, ca qua đêm, lặp tuần, đọc ETA, đổi model ↔ map, thêm/sửa/xóa lịch trên giao diện, tạo và đóng vụ, bề rộng 360.
3. `flutter run` lên được máy ảo Android, đã thử bản DEMO và tới được màn đăng nhập ở bản Supabase.
4. Có ảnh chụp máy ảo trong `anh_chup/`: lịch, form thêm, công việc, chi tiết vụ, cài đặt, chế độ tối.
5. Có `README.md`: cách chạy trong VS Code, các màn hình, bảng "tính năng → lesson → file", câu hỏi thầy có thể hỏi kèm trả lời ngắn.
6. Có `KET_QUA.md`: phiên bản Flutter, lệnh đã chạy kèm kết quả thật, việc chưa làm được, chỗ làm khác đề bài. Claude ở app chat sẽ đọc file này và code để kiểm tra lại.
