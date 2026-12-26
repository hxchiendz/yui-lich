# THAY ĐỔI — Yui Lịch

Mỗi đợt sửa ghi một mục ở đầu file: ngày, file thêm / sửa / chuyển, mỗi file một dòng lý do. Chiến dùng file này để review code. Lịch sử từng bước xem bằng `git log --oneline`.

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
