# KẾT QUẢ — Yui Lịch

Ghi ngày 20/12/2026. File này ghi đúng những gì đã chạy và thấy; việc chưa kiểm tra được ghi rõ ở mục 4.

## Đợt 7 (28/12/2026, `YEU_CAU_7.md`)

### Mục 1: Photo Picker có thấy file kéo thả không
Trên `yui_pixel`: `adb push tham_khao/Lich_tuan_mau.png /sdcard/Download/`, gửi thêm lệnh quét media (`MEDIA_SCANNER_SCAN_FILE`), rồi bấm 📷 → Chọn ảnh từ thư viện. **Có thấy**: ảnh nằm ở mục Recent. Chưa thử trường hợp không gửi lệnh quét.

### Mục 2–4: chọn file kéo thả
- **Thư viện thêm:** `file_selector` (pub.dev, Lesson 8): mở trình chọn file của Android, nơi ảnh vừa kéo thả nằm ở mục Recent.
- Mã mới ở `c_nho_yui/image_pick.dart`; nút máy ảnh có 3 dòng; chat trống có thẻ gợi ý kéo thả (chỉ Android).
- **Khác đề bài:** không nén JPEG 70% cho file chọn, vì `dart:ui` chỉ ghi được PNG và không thêm thư viện xử lý ảnh. Ảnh cạnh dài ≤ 1600 và dưới 4,2 MB được gửi nguyên; ảnh lớn hơn thì thu còn 1600 (nếu PNG vẫn nặng thì 1000).
- Sửa thêm một test ở màn Bài tập: kết quả phụ thuộc giờ chạy (hỏng khi chạy buổi sáng).

| Đã chạy thử | Kết quả |
|---|---|
| `flutter analyze`, `flutter test` | `No issues found!`, `All tests passed!` (233 test) |
| Bản DEMO: Chọn file → ảnh mẫu → gõ ngày → gửi | Trình chọn file thấy ảnh, ảnh hiện trong bong bóng, ra 6 thẻ mẫu. Ảnh `anh_chup/70`–`72` |
| Bản Supabase (`adb install -r`) | Mở được, màn Nhờ Yui hiện thẻ gợi ý, còn đăng nhập |

**Chưa chạy thử:** kéo thả bằng chuột thật (đã thay bằng `adb push … /sdcard/Download/` kèm lệnh quét media); gửi ảnh thật qua Gemini; chọn file sai loại hoặc quá lớn trên máy ảo (chỉ có test); thu nhỏ ảnh lớn trên máy ảo (chỉ có test).

## Đợt 6 (27/12/2026, `YEU_CAU_6.md`)

### Đã làm
- Sắp xếp lại `lib/` và `test/` theo chức năng (mục 2). Bài tập, điểm danh, thống kê tuần, nhập thời khóa biểu từ ảnh (mục 3–6). Tài liệu (mục 7).
- **Thư viện thêm:** `image_picker` (thư viện từ pub.dev, Lesson 8): cần để chọn ảnh từ thư viện hoặc chụp. Không thêm quyền Android, vì plugin mở app camera và bộ chọn ảnh của máy.
- Context7 không có trong phiên này. Đã dùng Superpowers (kế hoạch ở `docs/superpowers/plans/2026-12-27-dot-6.md`), Ponytail và UI UX Pro Max (chỉ phần kiểm tra khả năng tiếp cận).

### Đã chạy thử
| Việc | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` (229 test) |
| Bản DEMO trên máy ảo | Bài tập, form, điểm danh, chuyên cần, thống kê, chọn ảnh mẫu từ thư viện → 6 thẻ, dấu tím hạn nộp. Ảnh `anh_chup/60`–`66`, chế độ tối `67`, `68` |
| Bề rộng 360dp + chữ x2 trên máy ảo | Lịch, Bài tập, Thống kê không tràn. Các màn khác chỉ kiểm bằng test giao diện |
| Bản Supabase (`adb install -r`, còn phiên đăng nhập) | Mở được; danh sách bài tập, hàm `weekly_stats` và `attendance_summary` trả dữ liệu thật, không báo lỗi. Chỉ xem, không ghi |

### Chưa chạy thử
- **Ghi dữ liệu thật:** thêm / sửa / xóa bài tập, bấm điểm danh (upsert) trên Supabase.
- **Nhập ảnh qua Gemini thật:** ở DEMO, 6 thẻ là dữ liệu mẫu cố định (luôn lặp 10 tuần), không đọc ảnh. Cần Chiến: mở app đang đăng nhập → Nhờ Yui → nút máy ảnh → chọn ảnh thời khóa biểu (chép bằng `adb push tham_khao/Lich_tuan_mau.png /sdcard/Pictures/`) → gõ ngày học cuối → gửi → xem thẻ.
- Nút "Chụp ảnh" (camera) chưa bấm thử.
- Thông báo nhắc hạn bài tập chưa đợi để thấy kêu.
- Quên mật khẩu thật (từ đợt trước): vẫn chưa thử. Cần thêm `vn.hutech.yuilich://reset-password` vào Redirect URLs của Supabase.

### Điều thấy nhưng chưa sửa
- Thẻ "Tiếp theo" và bong bóng Yui có lúc lệch nhau 1 phút (ví dụ "Còn 11 phút" và "Còn 12 phút").

## 1. Môi trường

- Flutter 3.50.3 (stable), Dart 3.14.3, cài vào `C:\flutter` (máy không có ổ D nên dùng ổ C).
- Android SDK 36 + build-tools 36.0.0 + Platform 35 + emulator + system image `android-35;google_apis;x86_64`, cài vào `C:\Users\haxua\android-sdk` (thư mục SDK cũ trong `Program Files (x86)` cần quyền admin nên không ghi được). Đã chấp nhận license SDK để cài được.
- Máy ảo: `yui_pixel` (Pixel 6, Android 15 / API 35).
- `flutter doctor`: Flutter, Android toolchain, Chrome, thiết bị, mạng đều `[√]`. Chỉ còn `[!] Visual Studio` (thiếu workload C++), không liên quan vì app chỉ chạy Android.

## 2. Lệnh đã chạy và kết quả thật

| Lệnh | Kết quả |
|---|---|
| `flutter doctor` (lần đầu) | Android toolchain `[X]`: thiếu SDK 36 → đã cài thêm, doctor lần cuối `[√]` |
| `flutter create --platforms=android --org vn.hutech --project-name yui_lich .` | Chạy được. `lib/config.dart` và `CLAUDE.md` giữ nguyên (so sánh hash). `analysis_options.yaml` bị Flutter tự thêm 2 dòng exclude `build/**`, `android/**`; dòng exclude `tham_khao/**` vẫn còn |
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` (hiện **109** test, xem mục 2b và 2c) — 33 test lúc đầu (23 trong `test/logic_test.dart`, 10 trong `test/ui_test.dart`); sau khi thêm màn đăng nhập mới là 37 (thêm 4 trong `test/login_test.dart`) |
| `flutter build apk --debug --dart-define=DEMO=true` | Build được `app-debug.apk` |
| `flutter build apk --debug` (bản Supabase) | Build được |
| `adb install -r ...app-debug.apk` + `adb shell am start` | Cài và mở được trên máy ảo |

Các test gồm: trùng giờ (kể cả nối tiếp, mục tự sửa, ca qua đêm), `computeEnd` (qua đêm, qua tháng, hai giờ bằng nhau), lặp tuần (kiểm tra mọi tuần), đọc ETA (phút, 24h, AM/PM, múi giờ, giờ đã qua), model ↔ map, giới hạn 60 nhắc; giao diện thêm/sửa/xóa lịch, báo trùng giờ, lưu lỗi vẫn giữ nội dung + nút Thử lại, tạo và đóng vụ, nộp report không ghi đè, bề rộng 360 với chữ x1 và x2 trên cả 3 tab, chế độ tối.

### Chạy lại sau khi Chiến thêm màn đăng nhập mới

Chiến thêm `lib/screens/yui_face.dart`, `password_field.dart`, `reset_password_screen.dart`, `test/login_test.dart` và sửa `login_screen.dart`, `supabase_store.dart`. Tôi không sửa gì trong các file đó vì không có lỗi.

| Bước | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — **37 test** (23 `logic_test.dart`, 10 `ui_test.dart`, 4 `login_test.dart`) |
| `flutter build apk --debug` (bản Supabase) | Thành công |
| `adb install -r build\app\outputs\flutter-apk\app-debug.apk` | `Success`, **không** xóa dữ liệu app (không dùng `pm clear`) |

4 test mới: Yui nhắm mắt khi gõ mật khẩu đang ẩn và mở mắt khi hiện mật khẩu hoặc rời ô; Yui nhìn theo chuột (hướng ngang đo được); tách mã từ liên kết email; nút "Quên mật khẩu?" mở màn mới và mang theo email. Các test này không gõ mật khẩu thật (chuỗi giả trong test, không gửi đi đâu).

**Điều thấy trên máy ảo sau khi cài `-r`:** app mở thẳng vào màn chính (không hiện màn đăng nhập) với một lịch "work" tại "hutech", giao diện tối, màu xanh biển, nền Hoàng hôn. Vậy phiên đăng nhập được giữ qua việc cài lại và mở lại app. Cài đặt giao diện cũng đã đọc lại được, mà app không lưu cài đặt ở chỗ nào khác ngoài bảng `user_settings`; đây là bằng chứng mạnh rằng `upsert` chạy được, nhưng tôi không chứng kiến lúc ghi nên **chưa coi là đã kiểm tra**. Ảnh: `15_giu_phien_dang_nhap.png` (chứa lịch thật của Chiến trong máy ảo).

**Chưa chụp được `14_dang_nhap_supabase.png` mới và ảnh Yui nhắm mắt.** Máy ảo đang đăng nhập sẵn nên không có màn đăng nhập để chụp, và tôi không được tự đăng xuất (không thể gõ lại mật khẩu để vào lại). Tôi thử cất tạm file phiên của app (`shared_prefs/FlutterSharedPreferences.xml`) để mở màn đăng nhập rồi khôi phục. Bước xóa file bị hệ thống chặn nên tôi dừng, không tìm cách vòng. Hiện trạng: file phiên gốc không bị đụng (md5 `7f34a1c0…` giữ nguyên, kiểm tra sau khi bị chặn), bản sao tôi tạo đã xóa, app đã mở lại và vẫn đăng nhập. **File `14_dang_nhap_supabase.png` cũ đã bị tôi ghi đè nhầm bằng ảnh màn chính trong lúc chụp, rồi đổi tên thành `15_giu_phien_dang_nhap.png`, nên hiện không có file `14`.** Cách chụp tiếp: Chiến tự đăng xuất trong Cài đặt, rồi tôi chụp màn đăng nhập (mở mắt), bấm vào ô mật khẩu (không gõ gì) để chụp Yui nhắm mắt, rồi Chiến đăng nhập lại.

### Chạy lại sau 2 chỗ sửa trong `case_detail_screen.dart` và `schedule_form.dart` (do Chiến sửa)

Tôi không biết nội dung chi tiết 2 chỗ sửa (thư mục không có git để so sánh), chỉ kiểm tra lại kết quả:

| Bước | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — vẫn 33 test |
| `flutter build apk --debug --dart-define=DEMO=true` + cài + mở | Thành công. Chụp lại `01_lich.png` từ bản DEMO này |
| `flutter build apk --debug` (bản Supabase) + cài + mở | Thành công. Mở tới màn đăng nhập, chụp lại `14_dang_nhap_supabase.png` |

Thứ tự đúng yêu cầu: chụp `01_lich.png` từ DEMO **trước**, rồi mới cài bản Supabase. Máy ảo hiện đang chạy bản Supabase (đã xóa dữ liệu app trước khi mở).

**Các ảnh `02`–`13` chụp trước 2 chỗ sửa này và chưa chụp lại.** Nếu chỗ sửa ở form lịch hoặc chi tiết vụ làm đổi giao diện thì các ảnh `02`–`05` (form) và `07`–`10` (chi tiết vụ) có thể không còn khớp bản mới. Chưa chạy lại các luồng bấm trên máy ảo sau 2 chỗ sửa.

Lưu ý: tôi **không** chạy đúng lệnh `flutter run`. Tôi dùng `flutter build apk` + `adb install` + `adb shell am start` vì build nền ổn định hơn với mạng chậm của máy này. Kết quả trên máy ảo tương đương.

## 2b. Đợt 2 (YEU_CAU_2.md): chuỗi lặp, xem tháng, tìm kiếm, Yui nhắc thi, trợ lý AI

**Đã làm** (code + test):
- **Chuỗi lặp:** `seriesId` (UUID v4 tự tạo bằng `Random.secure()`) đi qua model ↔ map ↔ `weeklySeries`; xóa lịch thuộc chuỗi hiện 4 lựa chọn (Chỉ lịch này / Lịch này và các tuần sau / Cả chuỗi / Hủy) qua `AppStore.deleteSeries(seriesId, {from})`. Lịch cũ không có `seriesId` coi như lịch lẻ.
- **Xem tháng:** nút Tuần/Tháng, lưới tháng có chấm, mũi tên đổi tháng (`addMonths` kẹp ngày 31), chuyển ngày bằng `AnimatedSwitcher` + vuốt ngang, tôn trọng "giảm chuyển động".
- **Tìm kiếm:** `searchItems` bỏ dấu và hoa/thường, sắp sắp tới trước, đã qua sau; chạm kết quả mở form sửa.
- **Yui nhắc thi:** hàm thuần `yuiSays` (6 luật theo thứ tự, đếm theo ngày lịch nên qua nửa đêm vẫn đúng), mặt Yui chớp mắt/nhìn theo ngày được chọn bằng `Timer`.
- **Nhờ Yui (AI):** màn chat, Yui hỏi lại khi thiếu thông tin, trả về thẻ lịch đề xuất (Sửa / Bỏ / Lưu tất cả trong một lần ghi), báo trùng giờ. **AI không bao giờ tự lưu.** App chỉ gọi Edge Function `ai-schedule` bằng `client.functions.invoke`; không có khóa Gemini trong app.

**Lệnh và kết quả thật (code không đổi sau lần chạy này):**

| Lệnh | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — **89 test** = 37 (cũ) + 27 `test/dot2_logic_test.dart` + 25 `test/dot2_ui_test.dart` |
| `flutter build apk --debug --dart-define=DEMO=true` + cài + chạy trên máy ảo | Thành công; chụp ảnh `20`–`27` và chụp lại `01_lich.png` |
| `flutter build apk --debug` (bản Supabase) + `adb install -r build\app\outputs\flutter-apk\app-debug.apk` | `Success`, **không** `pm clear`. Mở lại: tiến trình chạy, log có "Supabase init completed", không có lỗi AndroidRuntime. Không chụp ảnh vì màn chính chứa dữ liệu thật của Chiến |

**Ảnh mới (bản DEMO):** `01_lich.png` (chụp lại), `20_yui_nhac_thi.png` (Yui nhắc kỳ thi), `21_xem_thang.png`, `22_tim_kiem.png` (gõ "di dong" ra "di động"), `23_nho_yui.png` (màn trợ lý, 3 gợi ý), `24_ai_hoi_lai.png` (AI hỏi lại), `25_the_lich_ai.png` (2 thẻ đề xuất, nút "Lưu 2 lịch"), `26_xoa_chuoi.png` (hộp thoại 4 lựa chọn), `27_sau_khi_xoa_tu_day.png` (chấm tuần sau biến mất). Trợ lý trong DEMO là `DemoAssistant` (kịch bản có sẵn), **không phải Gemini thật**.

**Lỗi thật tìm được và đã sửa trong đợt này:** `AnimatedSize` với thời lượng 0 (khi bật giảm chuyển động) làm assert → dùng `animatedSize` bỏ hẳn khi giảm chuyển động; nút Lưu ở màn trợ lý có thể bấm lần hai lúc đang hiện hộp thoại hỏi lại → thêm `saveLocked`; hai nút nổi trùng hero tag; chữ nhãn tràn khung khi rộng 360.

**Chưa kiểm tra thật (ghi rõ để không hiểu nhầm):**
- **`SupabaseAssistant` + Edge Function + Gemini thật:** chưa chạy. Tôi không deploy hàm, không giữ khóa Gemini. Chiến cần deploy `supabase/functions/ai-schedule` và đặt khóa phía server, rồi thử trên máy ảo. Chỉ test bằng `FakeAssistant`/`DemoAssistant` và test đọc JSON.
- **`series_id` và `deleteSeries` trên server thật:** `schema.sql` có ghi cột `series_id` (ghi là đã áp dụng) nhưng tôi không kiểm tra được cột có tồn tại trên Supabase. Ba kiểu xóa chuỗi chỉ chạy với `MemoryStore`; câu lệnh `.eq('series_id')` + `.gte('starts_at')` chưa chạy với server.
- Hoạt ảnh trượt, chớp mắt, nhìn theo: chỉ kiểm bằng code và test, chưa quay video chuyển động. "Giảm chuyển động" chỉ thử trong widget test, chưa thử bằng cài đặt hệ thống.
- Điều hướng bằng nút Back hệ thống của màn trợ lý chỉ thấy gián tiếp (một lần bấm Back làm thoát màn, nên mất dữ liệu chat là đúng thiết kế).
- Chưa thử trên điện thoại thật.

**Chỗ làm khác đề / thêm ngoài danh sách:**
- File mới ngoài danh sách cấu trúc: `lib/services/assistant.dart`, `lib/services/yui_says.dart`, `lib/screens/search_screen.dart`, `lib/screens/assistant_screen.dart`, `test/test_helpers.dart`, hai file test đợt 2.
- `lib/services/*` import `screens/ui.dart` (đảo chiều phụ thuộc) để dùng `weekdayName`… cho câu của Yui; chấp nhận vì ngắn, nếu thầy hỏi thì nói là chưa tách.
- Dùng `AnimatedSwitcher`, `SlideTransition`, `Timer`, `CustomPaint` (đã có từ đợt trước): **ngoài Lesson 2–6**, đã ghi trong README.
- Màn Lịch có hai nút nổi (Nhờ Yui + dấu +); form lịch có chế độ `draft` để sửa thẻ AI mà chưa ghi gì.
- `MemoryStore` đổi dữ liệu mẫu (kỳ thi "Cơ sở dữ liệu" sau 3 ngày, "Mạng máy tính" thành chuỗi 4 tuần) để ảnh DEMO minh họa được.
- Không thêm thư viện mới ở đợt 2. Không đổi RLS, không dùng khóa secret.
- **Vẫn còn từ đợt trước:** không có `14_dang_nhap_supabase.png`; ảnh `02`–`13` chụp trước đợt 2.

## 2c. Đợt 3 (YEU_CAU_3.md): thư viện pub.dev, JSON, REST API, chỉn chu

### Cách làm và công cụ
- Kế hoạch ngắn theo mục 0 → 6, làm xong mục nào chạy `analyze` (và `test` ở các mốc) mục đó.
- **Plugin/skill không có trong phiên này (ghi lại, làm tiếp):** Superpowers, Karpathy guidelines và Context7 **không có** trong danh sách skill/công cụ của phiên; chỉ có hook Ponytail. Tôi tự áp dụng các nguyên tắc đó (ngắn, sửa đúng chỗ, không thêm lớp trừu tượng) nhưng **không dùng được Context7**. Thay vào đó tôi tra phiên bản bằng `https://pub.dev/api/packages/<gói>` và dựa vào việc `flutter analyze`/test/build qua để xác nhận cách gọi API đúng (không đọc tài liệu từng gói qua Context7). Không dùng UI skill nào, chỉ chỉnh tay mục 5.

### Mục 0: trước khi làm
| Lệnh | Kết quả |
|---|---|
| `flutter pub get` | `Got dependencies!` |
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — 89 test |

### Thư viện thêm bằng `flutter pub add` (đúng 4 gói + 2 dev, không thêm gì khác)
`lottie ^3.8.2`, `dio ^5.11.1`, `url_launcher ^6.3.3`, `json_annotation ^4.12.0`; dev: `build_runner ^2.17.2`, `json_serializable ^6.15.2`.

### API ngày lễ: kết quả `curl` thật
`curl https://date.nager.at/api/v3/PublicHolidays/2026/VN` (và `/2027/VN`) → **HTTP 200**, trường `date, localName, name, countryCode, fixed, global, counties, launchYear, types`. **Chỉ trả 4 ngày cho VN mỗi năm**: Tết dương lịch (1/1), 30/4, 1/5, 2/9. **Không có Tết Nguyên đán và Giỗ Tổ**. Vì vậy `loadHolidays` lấy file dự phòng làm gốc rồi để API ghi đè ngày trùng (chỗ làm khác đề: đề nói chỉ dùng dự phòng khi lỗi).

**Ngày âm lịch trong `assets/holidays_vn.json` do tôi tự tính, chưa đối chiếu thông báo chính thức:** dùng `System.Globalization.ChineseLunisolarCalendar` của .NET: mùng 1 Tết 2026 = 17/2, 2027 = 6/2; 29 Tết = 16/2/2026 và 5/2/2027; Giỗ Tổ 10/3 âm = 26/4/2026 và 16/4/2027. Lịch Trung Quốc tính theo UTC+8 còn Việt Nam UTC+7, hai năm này trùng nhưng chưa đối chiếu nguồn chính thức. File ghi 5 ngày Tết (29 Tết + mùng 1–4); **không** ghi ngày nghỉ bù (ví dụ 27/4/2026) và không ghi ngày nghỉ thêm do Chính phủ quyết định từng năm. Chiến cần kiểm tra lại với thông báo nghỉ lễ của nhà nước.

### Đã làm theo từng mục
- **Mục 1:** `lib/links.dart` (một `const appLinks`, 10 link; link động lấy từ `supabaseUrl`), `lib/screens/links_screen.dart` (Sao chép + Mở bằng `url_launcher`, khung Thông tin: phiên bản `1.0.0` viết tay, DEMO hay Supabase, email). Cài đặt có mục mới "Liên kết & thông tin". `<queries>` cho `https` đã thêm vào AndroidManifest. "Chế độ DEMO/Supabase" suy ra từ việc có email hay không.
- **Mục 2:** `lib/models/holiday.dart` + `holiday.g.dart` (sinh bằng `dart run build_runner build --delete-conflicting-outputs`, `Wrote 2 outputs`), `lib/services/holidays.dart` (`dio.get` → `Holiday.fromJson`), `assets/holidays_vn.json` (20 dòng, 2026–2027). Màn chính tải 1 lần khi mở (`onlineHolidays: true` chỉ ở bản Supabase; DEMO/test chỉ dùng file dự phòng). Lịch: chữ số đỏ, dòng "🎉 Tên ngày lễ" đầu danh sách, luật `yuiSays` "Mai là … nè!" đặt sau "đang diễn ra" và "trong 60 phút".
- **Mục 3:** `lib/services/backup.dart` (`backupJson`, `restoreFromJson`), hai mục trong Cài đặt. Khôi phục: kiểm tra từng dòng (loại lạ, tên trống, kết thúc ≤ bắt đầu, ngày hỏng, nhắc lạ, không phải Map đều bị bỏ), báo "Thêm được X lịch, bỏ Y dòng sai", hỏi lại, lưu bằng một lần `addSchedules`, không xóa/ghi đè lịch đang có. **Giới hạn:** khôi phục hai lần cùng một bản sao lưu sẽ tạo **lịch trùng** (app không khử trùng); `series_id` được giữ nguyên nên các dòng cùng chuỗi vẫn cùng chuỗi.
- **Mục 4:** `assets/lottie/dang_nghi.json` (3 chấm nảy) và `lap_lanh.json` (ngôi sao) tự viết tay, widget `lib/screens/yui_lottie.dart` (tô theo màu chủ đạo bằng `ColorFiltered`, giảm chuyển động thì `animate: false`). Dùng ở: Yui đang nghĩ (thay vòng xoay), màn trống (chạy một lần), SnackBar sau khi lưu lịch AI (`'Đã lưu lịch Yui soạn.'`, chạy một lần). Chạy một lần (không lặp) ở màn trống và SnackBar để màn không có hoạt hình chạy mãi.
- **Mục 5:** `describeError` không còn hiện nguyên văn lỗi lạ (chi tiết chỉ `debugPrint`); `Reminders.sync` nối chuỗi (`_running`) nên lần sau đợi lần trước; `android:allowBackup="false"`; khoảng cách lẻ (3, 6, 10) đổi về bội số của 4/8 ở vài chỗ; thêm tooltip cho hai nút nổi "Nhờ Yui", "Tạo vụ"; màn trống có hướng dẫn; `showInfoSnack` thay thông báo cũ thay vì xếp hàng (lỗi tìm thấy khi test: bấm Sao chép rồi Mở thì thông báo lỗi bị kẹt phía sau).

### Lỗi thật tìm thấy và đã sửa trong đợt này
1. `box.dispose()` ngay sau hộp thoại "Khôi phục từ JSON" làm `TextField` đang đóng báo "TextEditingController was used after being disposed" → bỏ controller, lấy chữ bằng `onChanged`.
2. Hoạt hình Lottie lặp vô hạn ở màn trống làm `pumpAndSettle` của 17 test cũ không bao giờ xong → màn trống và SnackBar chạy một lần (`repeat: false`).
3. SnackBar xếp hàng (xem mục 5).

### Lệnh và kết quả thật (đợt 3)
| Lệnh | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — **109 test** = 89 cũ + 20 mới trong `test/dot3_test.dart` |
| `flutter build apk --debug --dart-define=DEMO=true` + `adb install -r` + chạy trên máy ảo | Thành công, chụp 5 ảnh mới |
| `flutter build apk --debug` (bản Supabase) + `adb install -r build\app\outputs\flutter-apk\app-debug.apk` | `Success`, **không** `pm clear`. Mở lại: app vào thẳng màn chính (phiên còn), màn trống có ngôi sao và dòng hướng dẫn, chế độ tối đọc rõ; log có "Supabase init completed" |

20 test mới: `Holiday.fromJson/toJson` + parse list + bỏ qua trường thừa + `holidayOn`; file dự phòng đủ 6 loại ngày lễ 2026 và 2027; `loadHolidays` offline, API giả (ghi đè theo ngày, đúng 2 địa chỉ `/2026/VN` và `/2027/VN`, chỉ gửi năm), API 404 → dự phòng; luật Yui ngày lễ (và thứ tự sau "đang diễn ra", "trong 60 phút"); sao lưu → khôi phục ra đúng lịch; 6 kiểu dòng sai bị bỏ đúng; JSON sai dạng ném `FormatException`; `describeError` không lộ lỗi lạ; màn Liên kết đủ 10 link và không có `sb_`/khóa; Sao chép ra clipboard + "Đã sao chép", Mở lỗi thì báo, không crash; ngày lễ trên lịch (chữ số đỏ, 🎉, màn trống); Lottie đọc được và giảm chuyển động thì đứng yên; Cài đặt → sao lưu → khôi phục (hỏi lại, không xóa lịch cũ).

**Về điều kiện "không chứa chữ `key`":** link Google AI Studio theo đề kết thúc bằng `/apikey`, nên test cho phép đúng một chuỗi chứa "key" là URL đó; ngoài ra không chuỗi nào có `sb_`, giá trị `supabaseKey` hay chữ `key`.

### Ảnh đợt 3 (bản DEMO, trong `anh_chup/`)
| Ảnh | Nội dung |
|---|---|
| `30_lien_ket.png` | Màn Liên kết & thông tin: khung Thông tin (1.0.0, DEMO), các link có Sao chép / Mở |
| `31_ngay_le.png` | Ngày 1/1/2027 được chọn: dòng "🎉 Tết dương lịch" đầu danh sách |
| `31b_ngay_le_chu_so_do.png` | Xem tháng, chọn ngày 2/1: số "1" của ngày lễ màu đỏ; ngày trống có ngôi sao Lottie |
| `32_sao_luu.png` | Hộp thoại "Sao lưu 8 lịch" với chuỗi JSON |
| `33_lottie_yui_nghi.png` | Màn Nhờ Yui: "Yui đang nghĩ…" với 3 chấm Lottie |

Ngoài ra trên máy ảo: bấm **Mở** ở một link → Chrome mở thật (`topResumedActivity = com.android.chrome`), nên `url_launcher` + `<queries>` chạy được; bấm Back thì quay lại app.

### Chưa kiểm tra / còn hạn chế (đợt 3)
- **Gọi API ngày lễ thật từ app chưa kiểm chứng trên máy ảo.** Đã `curl` thật (HTTP 200) và test bằng Dio giả; trên máy ảo chỉ chạy DEMO (không gọi mạng). Ở bản Supabase tôi không kiểm tra riêng việc API ghi đè hay không (kết quả trên lịch giống nhau vì file dự phòng đã có đủ ngày).
- **Câu "Mai là … nè!" chưa thấy trên máy ảo** (cần ngày hôm nay là ngày trước lễ, tôi không đổi đồng hồ máy ảo). Mới có test hàm `yuiSays`.
- Khôi phục từ JSON **chưa thử trên máy ảo** (chỉ test giao diện); sao lưu thì đã chụp. Chưa thử dán chuỗi dài bằng bàn phím thật.
- Chưa thử lưu lịch AI để thấy ngôi sao trong SnackBar trên máy ảo (SnackBar chạy một lần; mới thấy ở test và ngôi sao ở màn trống).
- `Reminders.sync` nối chuỗi: chỉ kiểm bằng đọc code và test cũ (plugin không có trên máy test), **chưa có test riêng** cho việc hai lần gọi chồng nhau.
- Ảnh/hoạt hình chạy mượt chưa quay video; Lottie ở chế độ tối đã thấy ở màn trống bản Supabase.
- `settings_screen.dart` thành 216 dòng và `test/dot3_test.dart` 259 dòng (đề nói file mới "nên" dưới 200 dòng; các file mới `lib/` đều dưới 100 dòng).
- Việc còn treo từ đợt trước (không thuộc đợt 3): không có `14_dang_nhap_supabase.png`; ảnh `02`–`13` chụp trước đợt 2; đăng nhập/quên mật khẩu/upsert thật chưa tự thử; Edge Function + Gemini thật và `series_id`/`deleteSeries` trên server **tôi chưa tự thử** (mục 7 ghi Claude ở app chat đã thử trên server thật ngày 21/12; tôi chưa kiểm lại từ app trên máy ảo).

## 2d. Đợt cuối (YEU_CAU_FINAL.md): git, sắp xếp thư mục, chọn nhanh, sơ đồ, GitHub

Ghi ngày 26/12/2026. Mỗi mục có commit riêng, xem `git log --oneline`; danh sách file đổi ở `THAY_DOI.md`.

### Công cụ
- Ponytail: hoạt động (hook của phiên). Superpowers và Karpathy có trong danh sách skill của phiên nhưng **tôi không gọi các skill đó**; kế hoạch làm thẳng theo thứ tự 0 → H của đề. Context7: không có trong phiên, tra cách dùng bằng đọc code sẵn có và chạy thử.

### Đã làm theo từng mục
- **0. Git:** `.gitignore` thêm các mục theo đề; `git init -b main`; commit đầu `Yui Lịch: app lịch Flutter + Supabase (Lesson 1-9, đã xong đợt 3)`. Trước commit đã kiểm `git status`: không có file nào thuộc danh sách bỏ qua. Tên và email người commit lấy từ `git config` sẵn có của máy (tên là `Ha Xuan Chien`, không dấu), không đặt lại. Một dòng chú thích trong `lib/config.dart` chứa tên khóa nhạy cảm (chỉ là lời dặn) đã được viết lại để bước kiểm lịch sử ở mục H không báo nhầm.
- **A. Thư mục:** chuyển `lib/screens/*` vào `a_dang_nhap/ b_lich/ c_nho_yui/ d_cong_viec/ e_cai_dat/ chung/` (dùng `git mv` nên lịch sử file còn), sửa import bằng script; tách 4 file test gộp theo đợt thành 11 file theo chức năng (`test/logic`, `b_lich`, `c_nho_yui`, `d_cong_viec`, `e_cai_dat`, `chung`). Sau khi chuyển: analyze sạch, **109 test vẫn qua** (đúng số cũ). `build_runner` chạy lại: "wrote 0 outputs" (file sinh vẫn đúng).
- **B. Chọn nhanh:** `lib/services/quick_pick.dart` (hàm thuần), `lib/screens/c_nho_yui/quick_pick_bar.dart`, nối vào `assistant_screen.dart`. 7 bước đúng thứ tự, chọn tiết thì bỏ bước 4, "Tên khác" gõ vào ô nhập, Quay lại / Làm lại, "Gửi cho Yui" ghép câu "từ 06:45 tới 09:00" rồi gọi `Assistant.ask` đúng một lần (bấm lần hai khi Yui đang nghĩ không gọi thêm). Yui hỏi lại thì hiện nút của bước đầu tiên chưa chọn, đã chọn đủ mà không đoán được thì hiện bước 4. Có thẻ lịch rồi thì thanh nhường chỗ cho thẻ.
- **C. Yui nói khi xem ngày lễ:** luật mới trước "đang xem ngày khác" trong `yuiSays` ("Thứ 6 là Tết dương lịch, nghỉ ngơi nha! Bạn có 1 lịch lúc 06:45."). Hiện tại có 8 luật.
- **D. Ảnh:** `34_chon_nhanh.png`, `35_chon_nhanh_xong.png`, `36_yui_ngay_le.png`, chụp từ bản DEMO trên máy ảo `yui_pixel`.
- **E. Sơ đồ:** `SO_DO_DO_AN.md` đủ 7 phần.
- **F. Tài liệu:** README (bỏ hai bảng trùng, thêm link sơ đồ), `THAY_DOI.md`, `CLAUDE.md` (phần Cấu trúc và Sau mỗi lần sửa).

### Lỗi thật tìm thấy khi làm và đã sửa
- Test chữ x2 ở 360 px bắt được: phần dưới màn Nhờ Yui (thanh chọn nhanh + ô nhập + dòng lưu ý) tràn 183 px. Sửa: phần dưới giới hạn 60% chiều cao, ô nhập cố định ở đáy, thanh chọn nhanh tự cuộn; rút chữ gợi ý ô nhập. (Cách này cũng giúp khi bàn phím mở.)
- Thanh chọn nhanh bị lệch vào giữa (cột co lại), thấy trên máy ảo; sửa bằng `CrossAxisAlignment.stretch`.
- Test cũ "báo trùng giờ ngay trên thẻ" hỏng vì danh sách bị thu nhỏ khi thanh chọn nhanh còn hiện; sửa bằng cách ẩn thanh khi đã có thẻ đề xuất.
- Khi tách test: `dart fix` xóa nhầm import vì file còn lỗi cú pháp; đã thêm lại import và kiểm lại.

### Lệnh và kết quả thật (đợt cuối)
| Lệnh | Kết quả |
|---|---|
| `flutter analyze` (sau mỗi mục và lần cuối) | `No issues found!` |
| `flutter test` (lần cuối) | `All tests passed!` **129 test** (109 cũ + 8 logic quick_pick + 8 giao diện chọn nhanh + 4 yuiSays xem ngày lễ) |
| `dart run build_runner build --delete-conflicting-outputs` | thành công, `wrote 0 outputs` |
| `flutter build apk --debug --dart-define=DEMO=true`, `adb install -r` | thành công; chụp 34, 35, 36 |
| `flutter build apk --debug` (bản Supabase), `adb install -r` (chạy lại sau commit link GitHub nên bản cài đã có 11 link) | `Success`, **không** chạy `pm clear`; mở lại vào thẳng màn chính, phiên đăng nhập còn, tiến trình app đang chạy, không có `AndroidRuntime` lỗi |
| `npx @mermaid-js/mermaid-cli` cho 5 sơ đồ Mermaid | cả 5 vẽ ra được, không lỗi cú pháp |

### GitHub (mục G, H)
- **G:** đã xóa `PROMPT.md`, `PROMPT_3.md`, `PROMPT_FINAL.md`, `YEU_CAU_2.md`, `YEU_CAU_3.md` và `YEU_CAU_FINAL.md`; các file này chưa từng được commit. Lệnh xóa không bị chặn.
- **H1:** kiểm toàn bộ lịch sử trước khi đẩy: `git log --all --name-only` không có file nào trong danh sách bỏ qua; `git grep` tìm khóa bí mật trong mọi commit không ra gì.
- **H3:** `gh auth status` đã đăng nhập sẵn (tài khoản `hxchiendz`); `gh repo create yui-lich --public --source . --remote origin --push` thành công, tên `yui-lich` không bị trùng. Repo: https://github.com/hxchiendz/yui-lich (công khai).
- **H4:** thêm "Mã nguồn trên GitHub" vào `lib/links.dart` (màn Liên kết có 11 link, test đã sửa theo), README, file này; analyze + test qua; commit `docs: thêm link repo GitHub` rồi `git push`.
- **H5 (đã kiểm một phần):** qua `gh api`: repo ở chế độ `public`, nhánh `main` có đủ commit, đúng số `git log --oneline` (12 sau lần đẩy đầu, thêm commit link ở H4 sau đó), cây file trên GitHub không có `tham_khao/`, `PROMPT*`, `YEU_CAU*`, ảnh `15_giu_phien_dang_nhap.png`. **Chưa tự mở trang web** nên chưa thấy tận mắt sơ đồ Mermaid được GitHub vẽ (Mermaid được vẽ ở trình duyệt); 5 sơ đồ đã vẽ được bằng `mermaid-cli` nên cú pháp đúng. Chiến mở `SO_DO_DO_AN.md` trên GitHub để xem.
- Email trong commit là email `git config` sẵn có của máy (hiện công khai trong lịch sử commit của repo công khai). Muốn ẩn thì đổi sang địa chỉ `noreply` của GitHub trước khi commit tiếp; lịch sử cũ không sửa (đề cấm `rebase`/`--amend`).

### Chưa kiểm tra / còn hạn chế (đợt cuối)
- Chưa gửi một câu chọn nhanh thật tới Edge Function / Gemini từ bản Supabase (bản DEMO dùng trợ lý mẫu). Câu ghép ra đúng chỉ được kiểm bằng test và bản DEMO; Gemini hiểu tốt tới đâu chưa biết.
- "Chọn ngày" và "Chọn giờ / Tới giờ…" chỉ kiểm ở mức test giao diện (hộp chọn ngày mở ra); chưa bấm tay trên máy ảo. "Tên khác" cũng chưa bấm tay trên máy ảo (có test giao diện).
- Chữ lớn / bàn phím mở trên máy ảo chưa thử; chỉ có test 360 px chữ x2.
- Máy ảo chạy chậm, vài lần bấm bằng `adb input tap` ăn lệch nhịp; ảnh 34–36 đã chụp lại đúng trạng thái, nhưng ảnh 35 có thanh tiêu đề hơi đậm (hiệu ứng Material khi danh sách cuộn).
- `SO_DO_DO_AN.md`: Lesson 1 và 7 không có mô tả trong `CLAUDE.md` / `SKILLS.md`; bảng chỉ ghi phần khởi tạo project ở Lesson 1 và không gắn tính năng nào vào Lesson 7. Chiến cần xem lại.
- `CLAUDE.md` mục "Kỹ thuật được dùng" vẫn ghi danh sách thư viện của đợt 1 (chưa nhắc `lottie`, `dio`, `url_launcher`, `json_*`); đề không yêu cầu sửa nên tôi không đụng.
- Ảnh `anh_chup/15_giu_phien_dang_nhap.png` có lịch thật nên không đưa lên GitHub (nằm trong `.gitignore`).

## 2e. Đợt 4 (YEU_CAU_4.md): database + đăng ký, cuộn mượt, đăng nhập động, bỏ màn Liên kết

Ghi ngày 26/12/2026. Mỗi mục A → F có commit riêng (`git log --oneline`); danh sách file đổi ở `THAY_DOI.md`.

### Công cụ
- Ponytail: hoạt động (hook của phiên). Superpowers và Karpathy có trong danh sách skill nhưng **tôi không gọi các skill đó**, làm thẳng theo thứ tự A → G. Context7: không có trong phiên.

### Đã làm
- **A:** `Profile`, `loadProfile`/`saveProfile` (Supabase chỉ `update`), `signup_screen.dart` (kiểm tra 5 lỗi, `signUp(data: {full_name, student_id})`), dòng "Chưa có tài khoản? Đăng ký", thẻ Hồ sơ + hộp thoại sửa trong Cài đặt, "Chào {tên}" ở màn Lịch (ẩn khi chưa có tên). `supabase/schema.sql` (phần `profiles` do app chat thêm) được commit cùng mục này, không sửa gì.
- **B:** `scrollBehavior: ...copyWith(overscroll: false)` trong `main.dart`; không màn nào tự đặt `physics`. Test bắt được lỗi khi bỏ dòng đó (đã thử).
- **C:** hướng nhìn của Yui nằm trong `ValueNotifier<Offset>`; con trỏ nhích không còn `setState` cả màn (test kiểm `Element.dirty`). `YuiFace` có chớp mắt 3–6 giây, thở nhẹ, mắt `easeOut` 200 ms; `auth_background.dart` dùng chung cho đăng nhập / đăng ký / quên mật khẩu (3 vòng tròn `RadialGradient` trôi 10 giây, form hiện dần 500 ms, lắc khi lỗi); "giảm chuyển động" thì đứng yên.
- **D:** xóa `links_screen.dart`, `links.dart`, mục trong Cài đặt, 2 test, `url_launcher` khỏi `pubspec.yaml` và khối `<queries>` https. README có bảng "Liên kết". Gói `url_launcher` vẫn nằm trong `pubspec.lock` vì `supabase_flutter` cần nó (gián tiếp), không còn trong `pubspec.yaml`.
- **E:** bỏ dòng "Đang chạy chế độ DEMO…"; không còn chữ DEMO nào hiện ra, `demoMode` và `MemoryStore` giữ nguyên.
- **F:** mục 4 của `SO_DO_DO_AN.md` thành "Database": ER (có `profiles`), bảng RLS, trigger `handle_new_user`, 5 lệnh SQL, 12 câu hỏi. Sơ đồ ER kiểm bằng `mermaid-cli`. Bốn lệnh `supabase_flutter` viết trong tài liệu: ba lệnh đầu và lệnh `update` hồ sơ khớp code; lệnh đếm vụ mở (`count().isFilter`) chỉ viết làm ví dụ, **app chưa dùng**, chỉ kiểm API có trong `postgrest 2.9.2`.

### Lệnh và kết quả thật (đợt 4)
| Lệnh | Kết quả |
|---|---|
| `flutter analyze` (sau mỗi mục và lần cuối) | `No issues found!` |
| `flutter test` (lần cuối) | `All tests passed!` **143 test** (129 trước đợt 4, bớt 2 test màn Liên kết, thêm 16) |
| `flutter pub remove url_launcher` | `Changed 1 dependency!` |
| `npx @mermaid-js/mermaid-cli` cho sơ đồ ER mới | vẽ ra được, không lỗi cú pháp |
| `flutter build apk --debug --dart-define=DEMO=true`, `adb install -r` | thành công; chụp 41, 42 |
| `flutter build apk --debug` (bản Supabase), `adb install -r` | `Success`, **không** chạy `pm clear`; mở lên vẫn đăng nhập sẵn (phiên giữ nguyên) |

### Ảnh đợt 4 (`anh_chup/`)
| Ảnh | Nội dung |
|---|---|
| `40_dang_ky.png` | Màn Đăng ký (bản **Supabase**, không phải DEMO: DEMO bỏ qua đăng nhập nên không vào được màn này) |
| `41_ho_so_cai_dat.png` | Thẻ Hồ sơ đầu tab Cài đặt, không còn dòng DEMO và mục Liên kết (DEMO) |
| `42_loi_chao.png` | "Chào Minh" dưới tiêu đề Yui Lịch (DEMO) |
| `43_dang_nhap.png` | Màn đăng nhập mới: nền vòng tròn mờ, dòng "Chưa có tài khoản? Đăng ký" (Supabase, Chiến tự đăng xuất) |
| `44_yui_nham_mat.png` | Chạm ô mật khẩu, Yui nhắm mắt; **không gõ gì** (Supabase) |

### Chưa kiểm tra / còn hạn chế (đợt 4)
- **Đăng ký thật chưa thử**: cần Chiến tự gõ mật khẩu. Vì vậy chưa thấy tận mắt `signUp` gửi `data` và trigger `handle_new_user` tạo hồ sơ từ app; cũng chưa thấy dòng "Hãy mở email xác nhận…" quay về đăng nhập với email điền sẵn (chỉ có test cho phần kiểm tra form và chuyển màn).
- **Đọc/sửa `profiles` thật từ app chưa kiểm chứng.** `loadProfile` lỗi thì bị bỏ qua êm (app dùng hồ sơ trống để không chặn việc mở app), nên không thấy lỗi nào trên máy ảo cũng chưa chứng minh được đọc thành công. Tài khoản cũ có hồ sơ trống nên không có lời chào; chưa bấm Sửa hồ sơ trên bản Supabase.
- Chưa quay video nên chưa thấy tận mắt độ mượt khi kéo ngón tay (chỉ có số liệu: test xác nhận không `setState` theo con trỏ). Hiệu ứng lắc khi lỗi, chớp mắt, thở chỉ kiểm bằng test; trên máy ảo chỉ thấy ảnh tĩnh.
- Vòng tròn `RadialGradient` nhìn kỹ thấy hơi có vân đồng tâm (banding) trên máy ảo; chưa làm gì thêm vì đề cấm blur.
- "Giảm chuyển động" chưa bật thử trên máy ảo (chỉ test).
- 5 file trong `lib/screens/a_dang_nhap/` được `dart format -l 160` nên diff có thêm vài dòng xuống hàng.
- `CLAUDE.md` mục "Kỹ thuật được dùng" vẫn ghi danh sách thư viện của đợt 1; tôi chỉ sửa cây thư mục.
- Chiến cần **đăng nhập lại** trên máy ảo (đã đăng xuất để chụp 43/44, tôi không gõ mật khẩu).

## 2f. Đợt 5 (YEU_CAU_5.md): làm lại giao diện theo mẫu tham khảo

Ghi ngày 26/12/2026. Mục A → G mỗi mục một commit (`git log --oneline`), mục H là kiểm tra, ảnh, tài liệu. Chỉ đổi giao diện; danh sách file ở `THAY_DOI.md`.

### Công cụ
- Skill `ui-ux-pro-max` có nạp, nhưng **tôi không chạy script tìm kiếm của nó**; quy tắc (tương phản 4.5:1, nút chạm ≥ 48, khoảng cách bội của 4/8, hỗ trợ giảm chuyển động) áp dụng thẳng và có test. `design-system`, `ui-styling` (dành cho shadcn/Tailwind, không dùng được với Flutter), Superpowers, Karpathy: **không gọi**. Ponytail: hoạt động (hook). Context7: không có trong phiên.

### Đã làm
- **A:** `theme.dart`: khoảng cách, bo góc, cỡ chữ, màu + icon cố định theo loại (học xanh dương, thi đỏ san hô, ca làm cam hổ phách, cá nhân xanh lá), đọc được ở sáng và tối (test tính độ tương phản ≥ 4.5:1).
- **B:** `month_strip.dart`: lịch tháng thu gọn (mặc định một tuần), kéo tay nắm/vuốt để mở, vuốt ngang đổi tuần/tháng, chấm màu tối đa 3, ngày lễ số đỏ. **C:** `now_card.dart`: thẻ Đang diễn ra / Tiếp theo gộp Yui + thanh tiến độ. **D:** `day_timeline.dart`: trục thời gian, vạch bây giờ, dòng "Rảnh …", mục đã qua mờ, ngày trống có lời mời. **E:** một nút "+" mở bảng "Thêm lịch" / "Nhờ Yui".
- **F:** form lịch 4 thẻ loại + 3 khối + nút Lưu cố định; Nhờ Yui bong bóng chat + thẻ đề xuất cùng màu loại; thanh chọn nhanh "Bước n/7 · …" + thanh tiến độ.
- **G:** Cài đặt chia 4 nhóm thẻ, **Đăng xuất đỏ có hỏi lại** (trước đây đăng xuất ngay); thẻ vụ có viền trái theo trạng thái; nền đăng nhập gradient mềm hơn.
- **Không đổi logic**, nhưng có hai chỗ hành vi nhìn thấy khác: (1) Đăng xuất giờ hỏi lại; (2) nút "Tuần/Tháng" và hai nút nổi cũ bỏ đi, thay bằng tay nắm và nút "+".

### Lệnh và kết quả thật (đợt 5)
| Lệnh | Kết quả |
|---|---|
| `flutter analyze` (sau mỗi mục A → G và lần cuối) | `No issues found!` |
| `flutter test` (sau mỗi mục; lần cuối) | `All tests passed!` **201 test** (143 trước đợt 5, thêm 58 test mới; không bỏ test nào) |
| `flutter build apk --debug --dart-define=DEMO=true`, `adb install -r` | thành công, chạy trên máy ảo `yui_pixel`; chụp 50–57 |
| `flutter build apk --debug` (bản Supabase), `adb install -r` | `Success`, **không** `pm clear`; mở lên vẫn đăng nhập sẵn và hiện lịch thật bằng giao diện mới |

### Test phải sửa (chỉ vì chữ/vị trí đổi, không bỏ test)
- `man_lich_test.dart`, `quick_pick_test.dart`, `tro_ly_test.dart`, `test_helpers.dart`: nút Tuần/Tháng → tay nắm; nút nổi "Nhờ Yui" → bảng chọn của "+"; câu ngày trống mới; tiêu đề bước "Bước 3/7 · Bắt đầu lúc" (bỏ dấu "?").
- `tro_ly_test.dart` (báo trùng giờ): thẻ đề xuất cao hơn nên thêm một lần cuộn lên để thấy thẻ đầu.
- `cai_dat_test.dart`: kéo thêm một đoạn để dòng "Sao lưu/Khôi phục" không nằm dưới thanh điều hướng.

### Ảnh đợt 5 (`anh_chup/`, bản DEMO)
| Ảnh | Nội dung |
|---|---|
| `50_lich_tuan.png` | Lịch ở dạng một tuần, thẻ Tiếp theo, trục thời gian (sáng) |
| `51_lich_thang_mo.png` | Lịch tháng mở ra, chấm màu, ngày lễ 1/1 số đỏ |
| `52_truc_thoi_gian_bay_gio.png` | Trục thời gian cuộn lên: vạch đỏ bây giờ, dòng "Rảnh 1 giờ 15 phút" |
| `53_nut_them.png` | Bảng chọn sau khi bấm "+" |
| `54_form_moi.png` | Form thêm lịch: 4 thẻ loại, khối Thông tin / Thời gian, nút Lưu cố định |
| `55_nho_yui_moi.png`, `55a_nho_yui_chon_nhanh.png` | Nhờ Yui: bong bóng + thẻ đề xuất (có cảnh báo trùng giờ); thanh chọn nhanh "Bước 1/7 · Việc gì" |
| `56_cai_dat_moi.png`, `56b_cai_dat_toi.png` | Cài đặt chia nhóm (sáng / tối) |
| `57_lich_toi.png`, `57b_cong_viec_toi.png` | Lịch và Công việc ở chế độ tối (viền trái theo trạng thái) |

### Chưa kiểm tra / còn hạn chế (đợt 5)
- **Chưa thử bằng tay**: cảm giác kéo/vuốt (độ mượt, ngưỡng vận tốc 200/250), chưa quay video; chỉ có test và ảnh tĩnh. Chưa bật "giảm chuyển động" thật trên máy ảo (chỉ test).
- **Chưa chụp các màn đăng nhập / đăng ký / đặt lại mật khẩu sau khi đổi nền gradient** (cần Chiến tự đăng xuất, tôi không gõ mật khẩu). Chưa xác nhận bằng mắt rằng vân đồng tâm đã hết; chỉ đổi sang 6 điểm dừng và độ đậm thấp hơn.
- Chưa kiểm nút ≥ 48 ở các màn đăng nhập / đăng ký (test mới chỉ phủ 3 tab); `TextButton` "Chưa có tài khoản? Đăng ký" dùng cỡ mặc định.
- Chưa kiểm bằng trình đọc màn hình (TalkBack); mới thêm `tooltip` / `Semantics` cho nút icon, thẻ loại, tay nắm.
- Vạch "bây giờ" trong thẻ đang diễn ra có thể cắt ngang dòng chữ phòng (thấy ở ảnh bản Supabase); chưa chỉnh.
- Ảnh bản Supabase (dữ liệu thật của Chiến) **không lưu vào `anh_chup/`** để không đưa dữ liệu cá nhân lên GitHub công khai.
- Các tham chiếu bố cục (Structured, Fiori/Ubuntu, Calendar.com, Notion Calendar, TapCal, Student planner) chỉ lấy ý tưởng, không sao chép giao diện hay mã.
- Câu hỏi còn mở từ đợt trước: có giữ `CLAUDE.md` trên GitHub không (Chiến chưa trả lời).

## 3. Đã thấy chạy trên máy ảo (bản DEMO) — ảnh trong `anh_chup/`

| Ảnh | Nội dung |
|---|---|
| `01_lich.png` | Tab Lịch: tuần T2→CN có chấm, thẻ "Tiếp theo" có Yui, trục thời gian, huy hiệu 2 vụ đang mở |
| `02_form_them.png` | Form thêm lịch, điền nhanh theo tiết, nhắc trước, lặp tuần |
| `03_form_sua.png` | Form sửa có nút Xóa lịch |
| `04_trung_gio.png` | Chọn Tiết 7-9 → điền 12:30–14:45 đúng bảng giờ → hộp thoại "Trùng giờ" nêu tên mục bị trùng |
| `05_lich_sau_khi_them.png` | Lịch sau khi chọn "Vẫn lưu" |
| `06_cong_viec.png` | Tab Công việc: lọc, chấm đỏ/vàng, nhãn Ưu tiên |
| `07_chi_tiet_vu.png`, `08_duyet_eta.png`, `09_sau_nop_report.png`, `10_da_dong_vu.png` | Chi tiết vụ, duyệt ETA, nộp report (nút khóa sau khi nộp), đóng vụ |
| `11_cai_dat.png`, `12_che_do_toi_cai_dat.png`, `13_che_do_toi_lich.png` | Cài đặt, chế độ tối + màu xanh ngọc + nền Đồi sương |
| `14_dang_nhap_supabase.png` | **Hiện không có file này** (xem mục 2: bị ghi đè nhầm rồi đổi tên). Lần chụp trước là màn đăng nhập bản Supabase |
| `15_giu_phien_dang_nhap.png` | Bản Supabase sau `adb install -r`: mở thẳng màn chính, phiên đăng nhập còn, tối + xanh biển + nền Hoàng hôn (chứa lịch thật của Chiến) |

Kiểm tra thêm bằng `adb shell dumpsys alarm`: sau khi bấm "Đặt nhắc ETA", báo thức của `ScheduledNotificationReceiver` có trong hệ thống; sau khi **Đóng vụ**, báo thức ETA đó biến mất.

Lỗi thật tìm thấy và đã sửa nhờ chạy thử: hai nút "+" trùng hero tag khi chuyển màn (test bắt được); chữ thanh trạng thái hệ thống trắng trên nền sáng (ảnh chụp bắt được); nút lặp tuần và tiêu đề tháng tràn khung khi chữ lớn; Gradle tự tải NDK 28 làm build hỏng nên đã bỏ `ndkVersion` (app không có code native).

## 4. Chưa làm / chưa kiểm tra được

- **Đăng nhập thật với Supabase tôi chưa tự thử** (quy tắc cấm tôi gõ mật khẩu). Chiến đã đăng nhập trên máy ảo; tôi chỉ thấy kết quả (phiên còn sau khi cài lại, có dữ liệu lịch), không chứng kiến lúc đăng nhập. Chưa kiểm tra: đăng ký, báo "mở email xác nhận", đổi tài khoản, đăng xuất, **quên mật khẩu** (gửi thư, dán liên kết, `verifyOTP`, `updateUser`; chỉ có test giao diện và test tách mã).
- **`upsert` của `user_settings`: có dấu hiệu chạy được nhưng chưa kiểm tra có chủ đích.** Cài đặt tối/xanh biển/Hoàng hôn xuất hiện lại sau khi cài lại app, và app chỉ lưu cài đặt ở bảng `user_settings`. Ghi chú thiết kế: `upsert` phải gửi `user_id` (khác quy tắc "không gửi `user_id` khi insert") để database biết dòng nào trùng khóa chính; RLS vẫn chỉ cho ghi dòng của chính mình. Để chốt: Chiến đổi một cài đặt, thoát hẳn app, mở lại, và xem dòng trong bảng `user_settings`.
- Chưa chụp ảnh màn đăng nhập mới và Yui nhắm mắt (lý do ở mục 2).
- Quên mật khẩu bắt người dùng sao chép địa chỉ liên kết trong thư rồi dán vào app (app chưa cấu hình để tự mở liên kết). Cách này chưa thử với thư thật.
- Chưa thử `describeError` với lỗi thật của Supabase; chỉ đọc code.
- Thông báo: mới xác nhận **đã đặt báo thức** vào hệ thống. Chưa đợi tới giờ để thấy thông báo hiện, chưa thử khởi động lại máy (boot receiver), chưa thử khi cấm exact alarm (nhánh lùi về inexact chưa chạy).
- Tải theo trang (`_all` trong `supabase_store.dart`, để vượt giới hạn 1000 dòng của Supabase) mới qua `analyze`, chưa chạy với server thật.
- Chưa thử trên điện thoại thật, chưa thử bản release, chưa thử cỡ chữ hệ thống lớn trên máy ảo (chỉ qua test với font Ahem rộng hơn Roboto).
- Chưa làm: file cấu hình ký bản release (đang dùng khóa debug mặc định). (`android:allowBackup="false"` đã thêm ở đợt 3.)

### Giới hạn đã biết (từ đợt rà soát)

- Chỉ đặt 60 mốc nhắc gần nhất và chỉ đặt lại khi mở app (theo đề). Nếu không mở app trong vài tuần thì nhắc sẽ hết.
- Mọi lỗi của `Reminders.sync` chỉ ghi `debugPrint`, người dùng không thấy. (Hai lần `sync` chồng nhau đã được nối chuỗi ở đợt 3.)
- Cập nhật vụ ghi lại cả dòng từ bản đang giữ trên màn hình, nên dùng 2 máy cùng lúc có thể ghi đè thay đổi của nhau.
- (đã sửa ở đợt 3) `describeError` không còn hiện nguyên văn lỗi lạ.

## 5. Chỗ làm khác đề bài

- **Thêm thư viện `material_ui`** (ngoài danh sách cho phép). Lý do: Flutter 3.50 tách Material sang gói này và đánh dấu `package:flutter/material.dart` là deprecated; template `flutter create` của chính SDK này đã có sẵn gói đó. Nếu giữ `flutter/material.dart` thì `flutter analyze` báo `deprecated_member_use` ở mọi file. Widget dùng y như lesson (Scaffold, Row, Text…), chỉ đổi dòng import.
- `lib/screens/ui.dart` là file thêm ngoài danh sách cấu trúc: hàm dùng chung (nhãn/màu theo loại lịch, định dạng ngày giờ, hộp thoại xác nhận, SnackBar Thử lại).
- Tab Cài đặt là tab thứ 3 (đề chỉ nêu tab 1 và 2 và màn settings).
- **Thêm ngoài đề** (do Chiến thêm): màn Quên mật khẩu, ô mật khẩu hiện/ẩn, mặt Yui nhìn theo con trỏ và nhắm mắt khi gõ mật khẩu. `yui_face.dart` dùng `CustomPaint` để vẽ mắt, kiến thức **ngoài Lesson 2–6**; đã ghi ở đầu file và trong README, Chiến cần giải thích được nếu thầy hỏi. Ba file mới `yui_face.dart`, `password_field.dart`, `reset_password_screen.dart` cũng nằm ngoài danh sách cấu trúc.
- `Supabase.initialize` dùng tham số `publishableKey` thay cho `anonKey` đã deprecated.
- **Đợt 3 thêm thư viện (được đề cho phép):** `lottie`, `dio`, `url_launcher`, `json_annotation`, dev `build_runner`, `json_serializable`. Có code generation **chỉ** cho `Holiday`. Thêm file ngoài danh sách cấu trúc: `lib/links.dart`, `lib/screens/links_screen.dart`, `lib/screens/yui_lottie.dart`, `lib/models/holiday.dart`(+`.g.dart`), `lib/services/holidays.dart`, `lib/services/backup.dart`, `assets/holidays_vn.json`, `assets/lottie/*.json`.
- Mọi đổi schema: **không có**. Không đụng RLS, không dùng khóa secret.

## 6. Cách Claude (app chat) có thể kiểm tra lại

1. `flutter pub get && flutter analyze && flutter test`
2. `flutter run --dart-define=DEMO=true` trên máy ảo Android.
3. Đọc `lib/models/schedule_item.dart` (logic trùng giờ, qua đêm, lặp tuần), `lib/services/eta.dart`, `lib/services/reminders.dart`, `lib/data/supabase_store.dart`.

## 7. Claude (app chat) kiểm tra lại ngày 21/12/2026

- **Lỗi tìm được:** hàm `ai-schedule` gửi sai `mimeType` nên 3 lần gọi từ app ngày 20/12 đều lỗi 502. Đã sửa và deploy lại (bản 9). App không phải sửa.
- **Đã đổi:** model chính `gemini-3.5-flash-lite`, dự phòng `gemini-3.6-flash` và `gemini-3.8-flash`. Máy chủ bắt buộc có chữ người dùng nói về giờ kết thúc, không có thì hỏi lại.
- **Đã thử với Gemini thật:** 7/7 câu đúng (gọi thẳng máy chủ, chưa thử lại từ app trên máy ảo).
- **Đã thử trên database thật:** cột `series_id`, xóa "từ tuần này về sau" và xóa cả chuỗi chạy đúng, có RLS (dòng thử đã hoàn tác).
- **Chưa thử:** gõ từ app tới khi lưu lịch, thông báo hiện đúng giờ, quên mật khẩu bằng email thật.

## YEU_CAU_5 mục 0 và mục I (27/12/2026)

| Lệnh | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — 210 test |
| `flutter build apk --debug --dart-define=DEMO=true`, `adb install -r` | chạy trên `yui_pixel`; chụp lại `50_lich_tuan.png`, `52_truc_thoi_gian_bay_gio.png` |
| `flutter build apk --debug` (bản Supabase), `adb install -r` | `Success`, không `pm clear`; vẫn đăng nhập sẵn |
| `adb shell am start -a android.intent.action.VIEW -d 'vn.hutech.yuilich://reset-password?error=access_denied&error_code=otp_expired'` | Mở đúng app (cả khi app đang tắt và đang mở), log có `handle deeplink uri`, hiện "Liên kết đã dùng hoặc hết hạn, hãy bấm Gửi lại thư." |

- Lần thử deep link đầu trên máy ảo báo câu chung "Đăng nhập chưa thành công" vì liên kết không có `error_description`; đã sửa `describeError` đọc thêm mã `otp_expired`.
- Ảnh 52 chụp khi tạm chỉnh giờ máy ảo về 13:30 để thấy vạch lúc đang diễn ra; đã bật lại giờ tự động.
- "Nút + che lịch cuối": khi chưa cuộn, nút vẫn nằm trên góc thẻ (nút nổi); cuộn hết thì lịch cuối nằm hẳn phía trên nút (ảnh 52).

**Chưa thử:**
- Đặt lại mật khẩu thật theo dạng `?code=` (bấm liên kết rồi dán địa chỉ localhost) và `#refresh_token=`: mới có test với auth giả. Cần Chiến gõ mật khẩu.
- Deep link thật từ thư: cần Chiến thêm `vn.hutech.yuilich://reset-password` vào Redirect URLs trên Supabase. Màn "Đặt mật khẩu mới" mới kiểm bằng test.
- Gửi thư thật với `redirectTo` và nút Gửi lại trên máy ảo (chỉ test).
- Màn Quên mật khẩu chưa nhìn trên máy ảo (máy đang đăng nhập sẵn).

