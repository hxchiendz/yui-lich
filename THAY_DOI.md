# THAY ĐỔI — Yui Lịch

Mỗi đợt sửa ghi một mục ở đầu file: ngày, file thêm / sửa / chuyển, mỗi file một dòng lý do. Chiến dùng file này để review code. Lịch sử từng bước xem bằng `git log --oneline`.

## 28/12/2026 — Đợt 7 mục 4: Test, ảnh, tài liệu

- `test/chuc_nang/c_nho_yui/anh_tkb_test.dart` (sửa): bảng 3 dòng, thẻ gợi ý, chọn file, sai loại / quá lớn, thu nhỏ ảnh.
- `anh_chup/70`–`72` (thêm). `SO_DO_DO_AN.md`, `CLAUDE.md`, `README.md`, `KET_QUA.md`: luồng ảnh, thư viện mới, cách kéo thả.

## 28/12/2026 — Đợt 7 mục 3: Gợi ý kéo thả

- `c_nho_yui/screens/assistant_screen.dart` (sửa): thẻ gợi ý kéo thả khi chat trống (chỉ Android); lỗi "ảnh quá lớn" chuyển sang SnackBar vì dòng báo cũ bị đẩy khỏi màn hình.

## 28/12/2026 — Đợt 7 mục 2: Chọn file ảnh đã kéo thả

- `pubspec.yaml`: thêm `file_selector` (Lesson 8) để mở trình chọn file của Android.
- `c_nho_yui/image_pick.dart` (thêm): `enum ImageFrom`, chọn ảnh từ file/thư viện/camera, kiểm tra loại và 10 MB, thu nhỏ cạnh dài 1600.
- `c_nho_yui/screens/assistant_screen.dart` (sửa): bảng chọn 3 dòng, lỗi mở ảnh hiện bằng SnackBar; phần gọi `image_picker` chuyển sang `image_pick.dart`.
- `test/chuc_nang/c_nho_yui/anh_tkb_test.dart` (sửa): cuộn bảng chọn khi chữ lớn.
- `test/chuc_nang/d_bai_tap/bai_tap_test.dart` (sửa, commit riêng): test phụ thuộc giờ chạy.

## 27/12/2026 — Đợt 6 mục 8: Ảnh chụp và kết quả

- `anh_chup/60`–`68` (thêm): ảnh bản DEMO của các màn mới, 2 ảnh chế độ tối.
- `KET_QUA.md`: việc đã chạy thử và chưa chạy thử của đợt 6.

## 27/12/2026 — Đợt 6 mục 7: Tài liệu

- `SO_DO_DO_AN.md`: cây thư mục mới, bảng từng chức năng, ER thêm `tasks` và `attendance`, `security invoker`, 4 câu hỏi.
- `CLAUDE.md`: phần cấu trúc và danh sách thư viện. `README.md`: cấu trúc và tính năng đợt 6.
- `docs/superpowers/plans/2026-12-27-dot-6.md`: kế hoạch làm đợt này.

## 27/12/2026 — Đợt 6 mục 6: Nhập thời khóa biểu từ ảnh

- `pubspec.yaml`: thêm `image_picker` (Lesson 8) để chọn ảnh từ thư viện hoặc chụp; không cần thêm quyền Android.
- `c_nho_yui/assistant.dart` (sửa): `ChatImage`, `ChatMessage.image`, `toJson` gửi `image`; `DemoAssistant` trả 6 thẻ theo ảnh mẫu.
- `c_nho_yui/screens/assistant_screen.dart` (sửa): nút 📷, ảnh nhỏ trong bong bóng, điền sẵn câu nhờ, báo ảnh quá lớn, câu ghi chú riêng tư nói cả ảnh.
- `test/chuc_nang/c_nho_yui/anh_tkb_test.dart` (thêm); `tro_ly_test.dart` (sửa câu ghi chú).

## 27/12/2026 — Đợt 6 mục 5: Thống kê tuần

- `lib/chuc_nang/f_thong_ke/` (thêm): `models/week_stats.dart`, `data/stats_data.dart` + `stats_memory.dart` (`weekly_stats()`), `screens/stats_screen.dart` (cột ngang vẽ bằng `FractionallySizedBox`, không thêm thư viện).
- `calendar_screen.dart` (nút "Thống kê" trên đầu), `settings_screen.dart` (dòng "Thống kê tuần"), `lib/du_lieu/` (nối).
- `test/chuc_nang/f_thong_ke/thong_ke_test.dart` (thêm); 2 test cũ sửa theo dòng mới trong Cài đặt.

## 27/12/2026 — Đợt 6 mục 4: Điểm danh

- `lib/chuc_nang/e_diem_danh/` (thêm): `models/attendance.dart` (kèm `summarizeAttendance` giống hàm SQL), `data/attendance_data.dart` + `attendance_memory.dart` (bảng `attendance`, `attendance_summary()`), `screens/attendance_buttons.dart`, `screens/attendance_screen.dart`.
- `b_lich`: form lịch học đã bắt đầu có 3 nút điểm danh; trục thời gian hiện ✓ / Trễ / Vắng; mở lịch học xong thì tải lại; luật Yui môn vắng ≥ 15%; thêm 5 buổi học mẫu đã qua.
- `lib/du_lieu/`, `home_screen.dart`, `settings_screen.dart` (sửa): nối phần mới, thêm nhóm "Học tập".
- `test/chuc_nang/e_diem_danh/diem_danh_test.dart` (thêm); `h_cai_dat/giao_dien_moi_test.dart` (sửa số nhóm/dòng).

## 27/12/2026 — Đợt 6 mục 3: Bài tập / deadline

- `lib/chuc_nang/d_bai_tap/` (thêm): `models/task_item.dart`, `data/tasks_data.dart` + `tasks_memory.dart` (bảng `tasks`), `screens/tasks_screen.dart`, `screens/task_form.dart`.
- `lib/du_lieu/` (sửa): `AppStore` thêm `loadTasks`, `addTask`, `updateTask`, `deleteTask`, `setTaskDone`.
- `lib/chung/home_screen.dart` (sửa): tab thứ 2 "Bài tập".
- `b_lich`: chấm tím ngày có hạn (`month_strip`, `theme.dart`), dòng "📌 Hạn nộp" (`day_timeline`), lựa chọn "Thêm bài tập" ở nút "+" (`calendar_screen`), nhắc hạn nộp chung giới hạn 60 (`reminders`), luật bài hạn trong 3 ngày (`yui_says`).
- `test/chuc_nang/d_bai_tap/bai_tap_test.dart` (thêm); `test/test_helpers.dart` (sửa): bảng "+" có thể phải cuộn ở chữ lớn.

## 27/12/2026 — Đợt 6 mục 2: mỗi chức năng một thư mục (không đổi logic)

Chỉ chuyển file và sửa import. Phần database tách khỏi `SupabaseStore` / `MemoryStore` thành `mixin` trong thư mục chức năng; tên hàm `AppStore` giữ nguyên.

File mới:
- `lib/chuc_nang/b_lich/data/schedules_data.dart`, `schedules_memory.dart`: bảng `schedules`.
- `lib/chuc_nang/g_cong_viec/data/cases_data.dart`, `cases_memory.dart`: bảng `cases`, `case_messages`.
- `lib/chuc_nang/h_cai_dat/data/settings_data.dart`, `settings_memory.dart`, `models/user_settings.dart`: bảng `user_settings` (`UserSettings` chuyển từ `app_store.dart`).
- `lib/chuc_nang/a_tai_khoan/data/profile_data.dart`, `profile_memory.dart`: bảng `profiles`.
- `lib/du_lieu/memory_base.dart`, `fetch_all.dart`: phần dùng chung.

File chuyển (cũ → mới):
- `lib/screens/chung/ui.dart` → `lib/chung/ui.dart`
- `lib/screens/chung/theme.dart` → `lib/chung/theme.dart`
- `lib/screens/chung/yui_lottie.dart` → `lib/chung/yui_lottie.dart`
- `lib/screens/a_dang_nhap/yui_face.dart` → `lib/chung/yui_face.dart`
- `lib/screens/b_lich/home_screen.dart` → `lib/chung/home_screen.dart`
- `lib/data/app_store.dart` → `lib/du_lieu/app_store.dart`
- `lib/data/memory_store.dart` → `lib/du_lieu/memory_store.dart`
- `lib/data/supabase_store.dart` → `lib/du_lieu/supabase_store.dart`
- `lib/models/profile.dart` → `lib/chuc_nang/a_tai_khoan/models/profile.dart`
- `lib/services/recovery_link.dart` → `lib/chuc_nang/a_tai_khoan/recovery_link.dart`
- `lib/models/schedule_item.dart` → `lib/chuc_nang/b_lich/models/schedule_item.dart`
- `lib/models/holiday.dart` → `lib/chuc_nang/b_lich/models/holiday.dart`
- `lib/models/holiday.g.dart` → `lib/chuc_nang/b_lich/models/holiday.g.dart`
- `lib/services/holidays.dart` → `lib/chuc_nang/b_lich/holidays.dart`
- `lib/services/reminders.dart` → `lib/chuc_nang/b_lich/reminders.dart`
- `lib/services/yui_says.dart` → `lib/chuc_nang/b_lich/yui_says.dart`
- `lib/services/assistant.dart` → `lib/chuc_nang/c_nho_yui/assistant.dart`
- `lib/services/quick_pick.dart` → `lib/chuc_nang/c_nho_yui/quick_pick.dart`
- `lib/models/work_case.dart` → `lib/chuc_nang/g_cong_viec/models/work_case.dart`
- `lib/services/eta.dart` → `lib/chuc_nang/g_cong_viec/eta.dart`
- `lib/services/backup.dart` → `lib/chuc_nang/h_cai_dat/backup.dart`
- `lib/screens/a_dang_nhap/login_screen.dart` → `lib/chuc_nang/a_tai_khoan/screens/login_screen.dart`
- `lib/screens/a_dang_nhap/signup_screen.dart` → `lib/chuc_nang/a_tai_khoan/screens/signup_screen.dart`
- `lib/screens/a_dang_nhap/reset_password_screen.dart` → `lib/chuc_nang/a_tai_khoan/screens/reset_password_screen.dart`
- `lib/screens/a_dang_nhap/auth_background.dart` → `lib/chuc_nang/a_tai_khoan/screens/auth_background.dart`
- `lib/screens/a_dang_nhap/password_field.dart` → `lib/chuc_nang/a_tai_khoan/screens/password_field.dart`
- `lib/screens/b_lich/calendar_screen.dart` → `lib/chuc_nang/b_lich/screens/calendar_screen.dart`
- `lib/screens/b_lich/month_strip.dart` → `lib/chuc_nang/b_lich/screens/month_strip.dart`
- `lib/screens/b_lich/now_card.dart` → `lib/chuc_nang/b_lich/screens/now_card.dart`
- `lib/screens/b_lich/day_timeline.dart` → `lib/chuc_nang/b_lich/screens/day_timeline.dart`
- `lib/screens/b_lich/schedule_form.dart` → `lib/chuc_nang/b_lich/screens/schedule_form.dart`
- `lib/screens/b_lich/search_screen.dart` → `lib/chuc_nang/b_lich/screens/search_screen.dart`
- `lib/screens/c_nho_yui/assistant_screen.dart` → `lib/chuc_nang/c_nho_yui/screens/assistant_screen.dart`
- `lib/screens/c_nho_yui/quick_pick_bar.dart` → `lib/chuc_nang/c_nho_yui/screens/quick_pick_bar.dart`
- `lib/screens/d_cong_viec/work_screen.dart` → `lib/chuc_nang/g_cong_viec/screens/work_screen.dart`
- `lib/screens/d_cong_viec/case_detail_screen.dart` → `lib/chuc_nang/g_cong_viec/screens/case_detail_screen.dart`
- `lib/screens/e_cai_dat/settings_screen.dart` → `lib/chuc_nang/h_cai_dat/screens/settings_screen.dart`
- `test/a_dang_nhap/dang_ky_ho_so_test.dart` → `test/chuc_nang/a_tai_khoan/dang_ky_ho_so_test.dart`
- `test/a_dang_nhap/dong_va_muot_test.dart` → `test/chuc_nang/a_tai_khoan/dong_va_muot_test.dart`
- `test/a_dang_nhap/login_test.dart` → `test/chuc_nang/a_tai_khoan/login_test.dart`
- `test/a_dang_nhap/quen_mat_khau_test.dart` → `test/chuc_nang/a_tai_khoan/quen_mat_khau_test.dart`
- `test/b_lich/day_timeline_test.dart` → `test/chuc_nang/b_lich/day_timeline_test.dart`
- `test/b_lich/form_moi_test.dart` → `test/chuc_nang/b_lich/form_moi_test.dart`
- `test/b_lich/lich_form_test.dart` → `test/chuc_nang/b_lich/lich_form_test.dart`
- `test/b_lich/man_lich_moi_test.dart` → `test/chuc_nang/b_lich/man_lich_moi_test.dart`
- `test/b_lich/man_lich_test.dart` → `test/chuc_nang/b_lich/man_lich_test.dart`
- `test/b_lich/month_strip_test.dart` → `test/chuc_nang/b_lich/month_strip_test.dart`
- `test/b_lich/now_card_test.dart` → `test/chuc_nang/b_lich/now_card_test.dart`
- `test/b_lich/tim_kiem_test.dart` → `test/chuc_nang/b_lich/tim_kiem_test.dart`
- `test/b_lich/xoa_chuoi_test.dart` → `test/chuc_nang/b_lich/xoa_chuoi_test.dart`
- `test/c_nho_yui/giao_dien_moi_test.dart` → `test/chuc_nang/c_nho_yui/giao_dien_moi_test.dart`
- `test/c_nho_yui/quick_pick_test.dart` → `test/chuc_nang/c_nho_yui/quick_pick_test.dart`
- `test/c_nho_yui/tro_ly_test.dart` → `test/chuc_nang/c_nho_yui/tro_ly_test.dart`
- `test/d_cong_viec/cong_viec_test.dart` → `test/chuc_nang/g_cong_viec/cong_viec_test.dart`
- `test/e_cai_dat/cai_dat_test.dart` → `test/chuc_nang/h_cai_dat/cai_dat_test.dart`
- `test/e_cai_dat/giao_dien_moi_test.dart` → `test/chuc_nang/h_cai_dat/giao_dien_moi_test.dart`
- `test/logic/chuoi_lap_test.dart` → `test/chuc_nang/b_lich/chuoi_lap_test.dart`
- `test/logic/logic_test.dart` → `test/chuc_nang/b_lich/logic_test.dart`
- `test/logic/ngay_le_sao_luu_test.dart` → `test/chuc_nang/b_lich/ngay_le_sao_luu_test.dart`
- `test/logic/quick_pick_test.dart` → `test/chuc_nang/c_nho_yui/quick_pick_logic_test.dart`
- `test/logic/yui_says_test.dart` → `test/chuc_nang/b_lich/yui_says_test.dart`

## 27/12/2026 — YEU_CAU_5 mục I: sửa nhỏ sau khi xem ảnh

- `lib/screens/b_lich/calendar_screen.dart` (sửa): đệm dưới 96 → 120 để lịch cuối cuộn lên hẳn trên nút "+".
- `lib/screens/b_lich/now_card.dart` (sửa): bong bóng Yui xuống dưới, tên lịch dài có cả bề ngang.
- `lib/screens/b_lich/day_timeline.dart` (sửa): vạch "bây giờ" khi đang diễn ra chỉ nằm ở cột giờ và đường dọc, không cắt chữ trong thẻ.
- `test/b_lich/day_timeline_test.dart`, `test/b_lich/now_card_test.dart` (sửa): kiểm tra hai chỗ trên.
- `anh_chup/50_lich_tuan.png`, `anh_chup/52_truc_thoi_gian_bay_gio.png` (chụp lại, bản DEMO).

## 27/12/2026 — YEU_CAU_5 mục 0: sửa Quên mật khẩu

- `lib/services/recovery_link.dart` (thêm): `parseRecovery` nhận liên kết chưa bấm, địa chỉ `?code=`, `#refresh_token=`, mã số, địa chỉ lỗi.
- `lib/screens/a_dang_nhap/reset_password_screen.dart` (sửa): gọi đúng hàm Supabase theo từng dạng, chữ hướng dẫn mới, nút Gửi lại khóa 60 giây, chế độ "Đặt mật khẩu mới" (2 ô) cho deep link.
- `lib/main.dart` (sửa): sự kiện `passwordRecovery` mở màn đặt mật khẩu; liên kết hết hạn thì báo.
- `lib/data/supabase_store.dart` (sửa): câu tiếng Việt cho liên kết đã dùng, sai máy, hết lượt gửi thư.
- `android/app/src/main/AndroidManifest.xml` (sửa): intent-filter `vn.hutech.yuilich://reset-password`, tắt deep link mặc định của Flutter.
- `test/a_dang_nhap/quen_mat_khau_test.dart` (thêm), `test/a_dang_nhap/login_test.dart` (bỏ test của hàm `tokenFromLink` đã thay).
- `README.md`, `SO_DO_DO_AN.md` (sửa): cách hoạt động, Redirect URLs, file mới.

## 26/12/2026 — Đợt 5 (YEU_CAU_5): làm lại giao diện theo mẫu tham khảo (chỉ giao diện, không đổi logic)

Mỗi mục A → G một commit riêng, mục H là kiểm tra + ảnh + tài liệu. Không đổi `AppStore`, model, schema, nhắc lịch hay luồng dữ liệu.

### A. Bộ thiết kế chung — commit `247135f`
- `lib/screens/chung/theme.dart` (thêm): khoảng cách bội của 4/8 (`Space`), bo góc (`Radii`: thẻ 16, nút 12, chip 20), cỡ chữ (`Sizes`: 22 / 16 đậm / 14 / 12), số có độ rộng cố định cho giờ, màu và icon cố định theo loại (`KindStyle`, `KindBadge`), `buildTheme` (nút cao ≥ 48).
- `lib/screens/chung/ui.dart` (sửa): bỏ `kindColors`, icon loại thành icon đặc, thêm `fmtDuration`.
- `lib/main.dart` (sửa): dùng `buildTheme`; màu chủ đạo người dùng chọn vẫn áp cho nút và thanh điều hướng.
- `lib/screens/b_lich/search_screen.dart`, `lib/screens/c_nho_yui/assistant_screen.dart` (sửa): thẻ dùng màu và `KindBadge` theo loại.
- `test/chung/theme_test.dart` (thêm): độ tương phản ≥ 4.5:1 của 4 loại ở sáng và tối.

### B. Lịch tháng thu gọn được — commit `8a30907`
- `lib/screens/b_lich/month_strip.dart` (thêm): mặc định một hàng tuần, kéo tay nắm hoặc vuốt xuống để mở cả tháng, vuốt lên để thu; vuốt ngang đổi tuần/tháng; hôm nay = viền màu chủ đạo, ngày chọn = nền đặc, ngày lễ = số đỏ, Chủ nhật nhạt hơn, tối đa 3 chấm màu theo loại. Tắt hiệu ứng khi bật "giảm chuyển động".
- `test/b_lich/month_strip_test.dart` (thêm).

### C. Thẻ Bây giờ / Tiếp theo gộp Yui — commit `281a7e7`
- `lib/screens/b_lich/now_card.dart` (thêm): Yui + bong bóng bên trái, bên phải tên, giờ, phòng; đang diễn ra thì có thanh tiến độ, sắp tới thì "Còn …". Chỉ đầy đủ khi xem hôm nay.
- `test/b_lich/now_card_test.dart` (thêm).

### D. Trục thời gian trong ngày — commit `6e1f3a3`
- `lib/screens/b_lich/day_timeline.dart` (thêm): cột giờ, vòng tròn icon màu trên đường dọc, thẻ cao theo thời lượng, dòng "Rảnh …" khi trống ≥ 30 phút, vạch đỏ "bây giờ" (chỉ hôm nay), mục đã qua mờ đi, ca qua đêm ghi "→ 06:00 hôm sau", ngày trống có Yui + lời mời thêm lịch.
- `test/b_lich/day_timeline_test.dart` (thêm).

### E. Một nút "+" — commit `8529eec`
- `lib/screens/b_lich/calendar_screen.dart` (sửa phần giao diện): ghép B + C + D, bỏ nút Tuần/Tháng, bỏ hai nút nổi, một nút "+" mở bảng chọn "Thêm lịch" / "Nhờ Yui"; chừa chỗ dưới để không che mục cuối.
- `test/b_lich/man_lich_moi_test.dart` (thêm), `test/test_helpers.dart`, `test/b_lich/man_lich_test.dart`, `test/c_nho_yui/quick_pick_test.dart`, `test/c_nho_yui/tro_ly_test.dart` (sửa): theo vị trí/chữ mới (nút Tuần/Tháng → tay nắm, FAB Nhờ Yui → bảng chọn).

### F. Form lịch và Nhờ Yui — commit `508aca6`
- `lib/screens/b_lich/schedule_form.dart` (sửa phần giao diện): 4 thẻ chọn loại có icon màu thay cho chip; 3 khối "Thông tin" / "Thời gian" / "Nhắc & lặp" có tiêu đề nhỏ; nút Lưu (và Xóa khi sửa) cố định ở đáy màn. Mọi key, kiểm tra, trùng giờ, lưu giữ nguyên.
- `lib/screens/c_nho_yui/assistant_screen.dart` (sửa): bong bóng chat bo tròn rõ ai nói (bạn bên phải nền màu chủ đạo, Yui bên trái kèm Yui nhỏ); thẻ đề xuất cùng màu và icon theo loại như màn Lịch.
- `lib/screens/c_nho_yui/quick_pick_bar.dart` (sửa): tiêu đề "Bước 3/7 · Bắt đầu lúc" + thanh tiến độ mảnh, nút chọn cao 48.
- `lib/screens/chung/theme.dart` (sửa): ô nhập bo góc 12.
- `test/b_lich/form_moi_test.dart`, `test/c_nho_yui/giao_dien_moi_test.dart` (thêm); `test/c_nho_yui/quick_pick_test.dart` (sửa chuỗi tiêu đề bước); `test/c_nho_yui/tro_ly_test.dart` (sửa: cuộn lên để thấy thẻ đầu vì thẻ cao hơn).

### G. Cài đặt, Công việc, đăng nhập — commit `d818d8f`
- `lib/screens/e_cai_dat/settings_screen.dart` (sửa): 4 nhóm thẻ có tiêu đề nhỏ (Hồ sơ, Giao diện, Dữ liệu, Tài khoản), dòng có icon trái và mũi tên phải; nút "Đăng xuất" đỏ ở đáy, hỏi lại trước khi đăng xuất (trước đây đăng xuất ngay).
- `lib/screens/d_cong_viec/work_screen.dart` (sửa): thẻ vụ có viền trái 4 theo trạng thái (đỏ chưa xem, vàng đang xử lý, xanh đã đóng); chấm giữ lại.
- `lib/screens/a_dang_nhap/auth_background.dart` (sửa): gradient 6 điểm dừng, độ đậm thấp hơn để bớt vân đồng tâm. Các màn đăng nhập/đăng ký/đặt lại mật khẩu đã dùng khoảng cách bội của 4/8 nên không đổi.
- `test/e_cai_dat/giao_dien_moi_test.dart` (thêm); `test/e_cai_dat/cai_dat_test.dart` (sửa: kéo thêm để dòng không nằm dưới thanh điều hướng).

### H. Kiểm tra, ảnh, tài liệu
- `test/chung/kich_thuoc_test.dart` (thêm): nút ≥ 48 cao ở 3 tab; 3 tab không tràn ở 360 px, chữ x1.3 và x2, sáng và tối.
- `anh_chup/50`–`57` (thêm): ảnh bản DEMO sáng và tối (xem `KET_QUA.md`).
- `KET_QUA.md`, `README.md`, `THAY_DOI.md` (sửa): ghi kết quả đợt 5, mục giao diện + nguồn tham khảo.

## 26/12/2026 — Đợt 4 (YEU_CAU_4), mục A: đăng ký và hồ sơ

### Thêm
- `lib/models/profile.dart`: model `Profile` (họ tên, MSSV), `fromMap`/`toMap` viết tay, `firstName` cho lời chào.
- `lib/screens/a_dang_nhap/signup_screen.dart`: màn đăng ký, hàm thuần `validateSignUp`, gửi họ tên/MSSV qua `data` của `signUp`.
- `test/a_dang_nhap/dang_ky_ho_so_test.dart`: test form đăng ký, `Profile`, lưu hồ sơ, thẻ Hồ sơ, lời chào.

### Sửa
- `lib/data/app_store.dart`, `memory_store.dart`, `supabase_store.dart`: thêm `loadProfile`/`saveProfile` (Supabase chỉ `update` dòng của mình, không insert vì trigger đã tạo).
- `lib/screens/a_dang_nhap/login_screen.dart`: bỏ nút Đăng ký phụ, thay bằng dòng "Chưa có tài khoản? Đăng ký"; đăng ký xong chưa có phiên thì điền sẵn email và nhắc xác nhận.
- `lib/screens/a_dang_nhap/password_field.dart`: thêm `errorText`.
- `lib/screens/b_lich/home_screen.dart`, `calendar_screen.dart`: tải hồ sơ cùng lần đầu, hiện "Chào {tên}" dưới tiêu đề.
- `lib/screens/e_cai_dat/settings_screen.dart`: thẻ Hồ sơ đầu trang + hộp thoại Sửa hồ sơ (đang lưu, lỗi kèm Thử lại).
- `supabase/schema.sql`: phần `profiles` do app chat thêm, commit cùng đợt (không đổi gì).
- `SO_DO_DO_AN.md`, `CLAUDE.md`, `README.md`: thêm `profile.dart`, `signup_screen.dart` vào cây thư mục.

## 26/12/2026 — Đợt cuối (YEU_CAU_FINAL): git, sắp xếp thư mục, chọn nhanh, sơ đồ, GitHub

### Chuyển chỗ (chỉ đổi đường dẫn và import, không đổi logic)
- `lib/screens/login_screen.dart`, `password_field.dart`, `reset_password_screen.dart`, `yui_face.dart` → `lib/screens/a_dang_nhap/`: nhóm màn đăng nhập.
- `lib/screens/home_screen.dart`, `calendar_screen.dart`, `schedule_form.dart`, `search_screen.dart` → `lib/screens/b_lich/`: nhóm lịch.
- `lib/screens/assistant_screen.dart` → `lib/screens/c_nho_yui/`: nhóm Nhờ Yui.
- `lib/screens/work_screen.dart`, `case_detail_screen.dart` → `lib/screens/d_cong_viec/`: nhóm công việc.
- `lib/screens/settings_screen.dart`, `links_screen.dart` → `lib/screens/e_cai_dat/`: nhóm cài đặt.
- `lib/screens/ui.dart`, `yui_lottie.dart` → `lib/screens/chung/`: phần dùng chung.
- `test/login_test.dart` → `test/a_dang_nhap/`, `test/logic_test.dart` → `test/logic/`: test đi theo nhóm của file được test.
- Các test cũ gộp theo từng đợt (`dot2_logic_test`, `dot2_ui_test`, `dot3_test`, `ui_test`) được tách theo chức năng vào `test/logic/`, `b_lich/`, `c_nho_yui/`, `d_cong_viec/`, `e_cai_dat/`, `chung/` (số test giữ nguyên 109 trước khi thêm test mới); hàm dùng chung gom vào `test/test_helpers.dart`.

### Thêm
- `lib/services/quick_pick.dart`: hàm thuần cho "chọn nhanh" (bước kế, ngày T2…CN, qua đêm, tóm tắt, ghép câu gửi Yui).
- `lib/screens/c_nho_yui/quick_pick_bar.dart`: thanh nút chọn nhanh trên ô nhập, có Quay lại / Làm lại / Gửi cho Yui.
- `test/logic/quick_pick_test.dart`, `test/c_nho_yui/quick_pick_test.dart`: test hàm thuần và giao diện chọn nhanh (kể cả 360 px, chữ x2).
- `anh_chup/34_chon_nhanh.png`, `35_chon_nhanh_xong.png`, `36_yui_ngay_le.png`: ảnh chụp từ bản DEMO.
- `SO_DO_DO_AN.md`: 7 phần sơ đồ Mermaid cho đồ án.
- `THAY_DOI.md`: file này.
- `.gitignore`: thêm `tham_khao/`, ảnh có lịch thật, `PROMPT*.md`, `YEU_CAU*.md`, khóa ký và `.env*`, `supabase/.temp/`.

### Sửa
- `lib/screens/c_nho_yui/assistant_screen.dart`: gắn thanh chọn nhanh; phần dưới tối đa 60% chiều cao (ô nhập luôn thấy, thanh chọn nhanh tự cuộn); chữ gợi ý ô nhập rút ngắn thành "Hoặc gõ tự do…" để khỏi chiếm chỗ ở chữ lớn.
- `lib/services/assistant.dart`: `DemoAssistant` ra thẻ lịch ngay khi câu có "tới" (câu của chọn nhanh đã đủ ý).
- `lib/services/yui_says.dart`: thêm luật "đang xem một ngày lễ" trước luật "đang xem ngày khác"; đánh lại số các luật.
- `lib/main.dart`, `lib/screens/**`, `lib/services/yui_says.dart`, `lib/services/assistant.dart`: chỉ sửa đường dẫn import sau khi chuyển file.
- `lib/links.dart`, `test/e_cai_dat/cai_dat_test.dart`: thêm link "Mã nguồn trên GitHub" (11 link), sửa số link trong test.
- `lib/config.dart`: sửa dòng chú thích để không chứa tên khóa nhạy cảm, tránh báo nhầm ở bước kiểm tra lịch sử trước khi đưa lên GitHub (giá trị không đổi).
- `test/logic/yui_says_test.dart`: thêm test xem ngày lễ, đánh lại số luật trong tên test.
- `README.md`: bỏ hai bảng trùng với sơ đồ, thêm link `SO_DO_DO_AN.md`, cấu trúc thư mục, hai câu hỏi về chọn nhanh.
- `KET_QUA.md`: thêm mục 2d (kết quả đợt cuối).
- `CLAUDE.md`: sửa phần "Cấu trúc" cho khớp thư mục mới; "Sau mỗi lần sửa" trỏ tới `SO_DO_DO_AN.md`.
