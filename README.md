# Yui Lịch

App quản lý và tạo lịch (Flutter, Android) cho môn Lập trình trên thiết bị di động.
Sinh viên: Hà Xuân Chiến, MSSV 2380612351.
Mã nguồn: https://github.com/hxchiendz/yui-lich (công khai). Sơ đồ đồ án: [SO_DO_DO_AN.md](SO_DO_DO_AN.md).

Gồm 2 phần: **Lịch** (lịch học, lịch thi, ca làm, cá nhân, có nhắc) và **Công việc** (vụ của tài xế, ETA). Đăng nhập bằng email qua Supabase.

## Cách chạy trong VS Code

1. Cài Flutter SDK, mở thư mục `YuiLich` trong VS Code, cài extension **Flutter** và **Dart**.
2. Mở terminal: `flutter pub get`. (Đã có sẵn `holiday.g.dart`; chỉ chạy `build_runner` khi sửa model, xem bước 7.)
3. Bật máy ảo Android (Ctrl+Shift+P → *Flutter: Launch Emulator*), hoặc cắm điện thoại bật gỡ lỗi USB. Kiểm tra máy được nhận: `flutter devices`.
4. **Bản DEMO** (không cần mạng, không cần đăng nhập, có dữ liệu mẫu quanh hôm nay):
   `flutter run --dart-define=DEMO=true`
5. **Bản thật** (đăng nhập Supabase): `flutter run`. Nút "Nhờ Yui" ở bản này gọi Edge Function `ai-schedule`, cần khóa Gemini đã cài trong Secrets của Supabase (không nằm trong app). Ở bản DEMO, "Nhờ Yui" dùng trợ lý mẫu có sẵn: câu đầu Yui hỏi lại, câu sau ra lịch.
6. Kiểm tra: `flutter analyze` và `flutter test`.
7. Sau khi sửa model `Holiday` (`lib/chuc_nang/b_lich/models/holiday.dart`): `dart run build_runner build --delete-conflicting-outputs` để sinh lại `holiday.g.dart`. File `.g.dart` đã nằm sẵn trong thư mục nên chạy app không cần bước này.

Muốn bấm F5 trong VS Code với bản DEMO: tạo `.vscode/launch.json` có `"args": ["--dart-define=DEMO=true"]`.

## Sơ đồ và bảng tra

Toàn bộ sơ đồ nằm trong **[SO_DO_DO_AN.md](SO_DO_DO_AN.md)** (GitHub tự vẽ Mermaid):

1. Kiến trúc tổng quan: App ↔ Supabase (Auth, Database có RLS, Edge Function `ai-schedule`) ↔ Gemini; API ngày lễ; thông báo trên máy.
2. Luồng màn hình.
3. Luồng "Nhờ Yui" (chọn nhanh hoặc gõ → Edge Function → Gemini → thẻ đề xuất → Lưu).
4. Database (5 bảng, quan hệ, RLS, trigger, 5 lệnh SQL mẫu, 12 câu hỏi về database): xem mục 4 của `SO_DO_DO_AN.md`.
5. Lớp model (`ScheduleItem`, `Remindable`, `AppStore`).
6. Cây thư mục theo thứ tự nên đọc, mỗi file một dòng "làm gì · Lesson nào".
7. Bảng tính năng → Lesson → file.

Ảnh chụp máy ảo nằm trong thư mục `anh_chup/` (lịch, form, công việc, chi tiết vụ, cài đặt, chế độ tối, đăng nhập, đăng ký, hồ sơ, lời chào, Nhờ Yui, ngày lễ, sao lưu, Lottie, chọn nhanh, giao diện mới đợt 5 sáng và tối).

## Giao diện (đợt 5)

Giao diện làm lại theo các mẫu sau, chỉ lấy ý tưởng bố cục, không sao chép mã hay hình:

| Mẫu tham khảo | Lấy ý tưởng gì | Nằm ở |
|---|---|---|
| Structured | Trục thời gian dọc, vòng tròn icon màu | `day_timeline.dart` |
| Fiori / Ubuntu Calendar | Lịch tháng thu gọn thành một tuần, kéo để mở | `month_strip.dart` |
| Calendar.com, Notion Calendar | Tối giản, một nút thêm, nhiều khoảng trắng | `calendar_screen.dart` |
| TapCal | Tô nổi ngày lễ, Chủ nhật | `month_strip.dart` |
| Student planner | Màn chính trả lời "đang là gì, tiếp theo là gì" | `now_card.dart` |

Bộ thiết kế chung (khoảng cách bội của 4/8, bo góc 16/12/20, màu và icon cố định theo loại lịch) nằm trong `lib/chung/theme.dart`. Ảnh chụp: `anh_chup/50_…` đến `57b_…`.

## Cấu trúc thư mục `lib/`

Mỗi chức năng một thư mục trong `lib/chuc_nang/` (a tài khoản, b lịch, c nhờ Yui, d bài tập, e điểm danh, f thống kê, g công việc, h cài đặt); `lib/chung/` dùng chung, `lib/du_lieu/` là kho dữ liệu. Xem cây đầy đủ ở `SO_DO_DO_AN.md` mục 6.

## Tính năng đợt 6

- **Bài tập** (tab thứ 2): hạn nộp, nhắc trước tới 1 ngày, chấm tím trên lịch.
- **Điểm danh**: mở một lịch học đã bắt đầu rồi chọn Có mặt / Trễ / Vắng. Màn **Chuyên cần** cho biết tỉ lệ vắng từng môn.
- **Thống kê tuần**: giờ học, thi, làm, cá nhân; bài tập xong; chuyên cần.
- **Nhập thời khóa biểu từ ảnh**: Nhờ Yui → nút máy ảnh → chọn ảnh → ghi ngày học cuối → gửi → xem thẻ rồi lưu.

### Gửi ảnh từ máy tính bằng cách kéo thả (máy ảo)

1. Kéo file ảnh (JPG, PNG, WEBP, tối đa 10 MB) từ Windows thả vào cửa sổ máy ảo. Máy ảo chép ảnh vào `Download`.
2. Trong app: Nhờ Yui → nút máy ảnh → **Chọn file (kéo thả từ máy tính)** → chọn ảnh ở mục Recent.
3. Ghi thêm ngày học cuối rồi gửi.

## Liên kết

App không còn màn "Liên kết"; các địa chỉ hay dùng khi làm và bảo vệ đồ án nằm ở đây. Không có khóa hay mật khẩu nào trong bảng.

| Tên | Link | Dùng để |
|---|---|---|
| GitHub repo | https://github.com/hxchiendz/yui-lich | Xem toàn bộ code và lịch sử commit |
| Supabase: tổng quan | https://supabase.com/dashboard/project/zvebwqtzwkldjmmhiwkd | Trang chính của project |
| Supabase: bảng dữ liệu | https://supabase.com/dashboard/project/zvebwqtzwkldjmmhiwkd/editor | Xem và sửa các bảng lịch, vụ việc, hồ sơ |
| Supabase: người dùng | https://supabase.com/dashboard/project/zvebwqtzwkldjmmhiwkd/auth/users | Danh sách tài khoản đăng nhập |
| Supabase: Edge Functions | https://supabase.com/dashboard/project/zvebwqtzwkldjmmhiwkd/functions | Hàm `ai-schedule` cho màn Nhờ Yui |
| Supabase: Secrets | https://supabase.com/dashboard/project/zvebwqtzwkldjmmhiwkd/functions/secrets | Nơi cất khóa Gemini phía máy chủ |
| API URL của app | https://zvebwqtzwkldjmmhiwkd.supabase.co | Địa chỉ máy chủ mà app gọi |
| Địa chỉ hàm AI | https://zvebwqtzwkldjmmhiwkd.supabase.co/functions/v1/ai-schedule | Edge Function nhận câu của người dùng |
| Google AI Studio | https://aistudio.google.com/apikey | Nơi tạo khóa Gemini (khóa chỉ để ở Secrets) |
| API ngày lễ (Nager.Date) | https://date.nager.at | Nguồn ngày lễ Việt Nam trên lịch |
| pub.dev | https://pub.dev | Kho thư viện Dart và Flutter |

## Câu hỏi thầy có thể hỏi

**Vì sao `ScheduleItem` là abstract class?**
Vì không có "lịch chung chung", chỉ có học, thi, ca làm, cá nhân. Lớp cha giữ phần chung (tên, giờ, phòng, ghi chú), lớp con chỉ khai báo `kind`.

**Mixin `Remindable` dùng làm gì, sao không kế thừa?**
Dart chỉ cho kế thừa một lớp. Mixin thêm khả năng "tính giờ nhắc" (`remindAt = startsAt - remindMinutes`) mà không bắt phải ở chung một cây kế thừa.

**`setState` dùng khi nào?**
Khi dữ liệu của màn hình đổi (ví dụ chọn ngày khác), gọi `setState` để Flutter vẽ lại `build`. Không dùng Provider/Bloc, chỉ `setState` và truyền hàm callback xuống màn con.

**Tại sao sau `await` phải kiểm tra `mounted`?**
Trong lúc đợi mạng, người dùng có thể đã thoát màn hình. Gọi `setState` hoặc `Navigator` trên màn đã bị hủy sẽ báo lỗi.

**Ca làm 21:00–06:00 tính sao?**
Hàm `computeEnd`: giờ kết thúc nhỏ hơn giờ bắt đầu thì cộng thêm 1 ngày. Hai giờ bằng nhau thì báo lỗi. Mục xếp theo ngày bắt đầu.

**Kiểm tra trùng giờ thế nào?**
Hai khoảng giờ trùng khi `A.bắt đầu < B.kết thúc` và `A.kết thúc > B.bắt đầu`. Nối tiếp nhau (10:00 hết, 10:00 bắt đầu) không tính là trùng. Khi sửa thì bỏ qua chính mục đang sửa (so id).

**Vì sao lưu giờ UTC?**
UTC không đổi theo múi giờ. Khi lưu dùng `toUtc().toIso8601String()`, khi hiện dùng `toLocal()`.

**Nhắc lịch hoạt động ra sao khi app đã đóng?**
`flutter_local_notifications` đặt báo thức với hệ điều hành Android (`zonedSchedule`), nên Android tự bắn thông báo. Mỗi lần tải dữ liệu app hủy hết và đặt lại tối đa 60 mốc gần nhất (Android giới hạn số alarm).

**Sao dùng `USE_EXACT_ALARM`?**
Đây là app lịch, được Google cho phép đặt báo thức chính xác. Nếu máy không cho thì app lùi về chế độ inexact (có thể trễ vài phút) chứ không bị crash.

**RLS là gì? Sao khóa trong `config.dart` công khai được?**
Khóa `publishable` chỉ là khóa công khai. Row Level Security trong database chỉ cho mỗi người đọc/ghi dòng có `user_id` bằng chính mình, nên không có đăng nhập thì không đọc được gì.

**Sao không gửi `user_id` khi insert?**
Cột `user_id` có `default auth.uid()`, database tự điền, client không thể giả mạo. Riêng `upsert` của `user_settings` phải gửi `user_id` để database biết dòng nào bị trùng khóa chính; RLS vẫn đảm bảo chỉ ghi được dòng của mình.

**Đọc ETA ra sao?**
`lib/chuc_nang/g_cong_viec/eta.dart` dùng regex tìm "ETA 18:30", "ETA 6:30 PM", "ETA in 25 minutes". App chỉ **đề xuất**, người dùng duyệt mới đặt nhắc. Giờ đã qua trong ngày hiểu là hôm sau. Nếu tin ghi múi giờ khác (PT, CT, ET, UTC) thì app không tự đoán mà để người dùng chọn giờ.

**`MemoryStore` và `SupabaseStore` khác nhau gì?**
Cùng cài đặt `AppStore`, nên giao diện không cần biết dữ liệu ở đâu. `MemoryStore` dùng cho DEMO và test (không cần mạng), `SupabaseStore` dùng khi đăng nhập thật.

**Yui nhắm mắt khi gõ mật khẩu hoạt động thế nào?**
Ô mật khẩu có một `FocusNode`. Mỗi lần ô được chọn hoặc bỏ chọn, màn đăng nhập gọi `setState`. Yui nhắm mắt khi `mật khẩu đang ẩn && ô mật khẩu đang được chọn`. Bấm nút "Hiện mật khẩu" thì Yui mở mắt để người dùng nhìn thấy chữ.

**Yui nhìn theo con trỏ ra sao?**
Màn đăng nhập bọc trong `Listener` bắt vị trí chuột/ngón tay (`onPointerHover`, `onPointerDown`, `onPointerMove`). Tính vector từ tâm mặt Yui tới con trỏ, chia cho 160 rồi giới hạn độ dài tối đa là 1, truyền vào `YuiFace(look: ...)`. Khi gõ email, Yui nhìn xuống và liếc dần từ trái sang phải theo số chữ đã gõ.

**`CustomPaint` có trong lesson không?**
Không, đây là phần thêm ngoài lesson (đã ghi ở đầu file `yui_face.dart`). Lý do: ảnh `yui.png` chỉ có đôi mắt mở, nên app vẽ da che mắt cũ rồi vẽ mắt mới (mở/nhìn/nhắm). Nếu thầy hỏi: `CustomPaint` cho vẽ trực tiếp bằng `Canvas` (`drawOval`, `drawArc`); chỉ dùng cho đôi mắt, còn lại vẫn là `Stack`/`Image`/`Column` như lesson.

**Quên mật khẩu đi qua mấy bước?**
(1) Nhập email → `resetPasswordForEmail` gửi thư (nút "Gửi lại thư" khóa 60 giây; Supabase miễn phí chỉ gửi khoảng 2 thư mỗi giờ). (2) Dán vào app; hàm thuần `parseRecovery` (`lib/chuc_nang/a_tai_khoan/recovery_link.dart`) nhận ra dạng nào:

| Người dùng dán | App gọi |
|---|---|
| Liên kết trong thư chưa bấm (`?token=…`) | `verifyOTP(tokenHash:)` |
| Địa chỉ sau khi bấm (`localhost:3000/?code=…`), phải cùng máy đã bấm "Gửi email" | `exchangeCodeForSession` |
| Địa chỉ sau khi bấm (`#…refresh_token=…`) | `setSession` |
| Mã số | `verifyOTP(email, token)` |
| Địa chỉ có `error=` | báo "Liên kết đã dùng hoặc hết hạn" |

(3) `updateUser` đặt mật khẩu mới. Nếu bước này lỗi thì bấm lại không xác thực lần nữa vì liên kết chỉ dùng được một lần.

**Mở thẳng app từ thư (deep link).** Vào Supabase → Authentication → URL Configuration → **Redirect URLs**, thêm `vn.hutech.yuilich://reset-password`. Sau đó bấm liên kết trong thư **trên điện thoại** thì app tự mở màn "Đặt mật khẩu mới". Chưa thêm thì Supabase quay về localhost, vẫn dùng được cách dán địa chỉ ở trên.

**Edge Function là gì? Vì sao gọi AI qua Edge Function mà không gọi thẳng từ app?**
Edge Function là một đoạn code chạy trên máy chủ Supabase (`supabase/functions/ai-schedule/index.ts`), app gọi bằng `client.functions.invoke('ai-schedule', body: {...})`. Khóa Gemini nằm trong Secrets của Supabase, **không nằm trong app**; nếu để trong app thì ai giải nén app cũng lấy được khóa. Hàm còn kiểm tra người gọi đã đăng nhập (tránh người lạ dùng hết lượt miễn phí) và kiểm tra lại kết quả của AI (ngày không có thật như 31/2, hai giờ bằng nhau thì bỏ).

**Vì sao AI không tự lưu lịch?**
AI có thể hiểu sai (nhầm "7h" sáng hay tối, nhầm thứ). Lưu nhầm 10 tuần lịch rất khó dọn. Nên Edge Function **không ghi database**, app chỉ hiện thẻ đề xuất; người dùng xem, sửa hoặc bỏ rồi bấm "Lưu N lịch" thì app mới ghi, một lần cho tất cả. Trùng giờ cũng ghi ngay trên thẻ, và vẫn hỏi lại trước khi lưu.

**`AnimatedSwitcher` hoạt động thế nào?**
Nó giữ một widget con và khi con **đổi key** thì tự chạy hiệu ứng: con cũ ra, con mới vào (trong `transitionBuilder`). Danh sách của mỗi ngày có `key: ValueKey(ngày)` nên đổi ngày là chuyển cảnh. App dùng `SlideTransition` + `FadeTransition`: sang ngày sau vào từ phải, về ngày trước vào từ trái, 250ms. Đây là kiến thức ngoài lesson. Nếu người dùng bật "giảm chuyển động" của Android thì thời lượng là 0 và đổi ngay.

**Vì sao bấm nhanh liên tục không bị sai ngày?**
Ngày đang chọn chỉ nằm ở một biến `selected` trong `setState`; hiệu ứng chỉ là hình ảnh trình diễn theo key của ngày. Dù hiệu ứng cũ chưa chạy xong, danh sách mới luôn đúng ngày cuối cùng.

**Lặp hằng tuần lưu thế nào? Sao có `seriesId`?**
Mỗi tuần là một dòng riêng trong bảng `schedules`. Từ 2 tuần trở lên, mọi dòng dùng chung một `seriesId` (UUID v4 tự tạo bằng `Random.secure()`). Nhờ đó xóa được "cả chuỗi" hoặc "từ lịch này trở đi" chỉ bằng một lệnh `delete().eq('series_id', ...)`. Sửa một lịch trong chuỗi chỉ đổi đúng lịch đó. Lịch cũ chưa có `seriesId` là lịch lẻ.

**Tìm "toan" ra "Toán" bằng cách nào?**
Hàm `foldText` đổi chữ thường và thay mọi chữ có dấu thành chữ không dấu (bảng `à á ạ … → a`, `đ → d`) cho cả chữ cần tìm lẫn nội dung lịch, rồi kiểm tra nội dung có chứa mọi từ đã gõ không.

**Yui nói câu gì do đâu?**
Hàm thuần `yuiSays(items, selectedDay, now)` ở `lib/chuc_nang/b_lich/yui_says.dart` kiểm tra 8 trường hợp theo thứ tự (đang diễn ra, sắp bắt đầu trong 60 phút, mai là ngày lễ, đang xem một ngày lễ, đang xem ngày khác, có thi trong 14 ngày, hôm nay còn lịch, rảnh) và trả về câu đầu tiên đúng. Số ngày tính theo ngày trên lịch chứ không theo 24 giờ. Viết thành hàm thuần nên test được, không cần mở giao diện.

**Vì sao chớp mắt dùng `Timer` hẹn một lần rồi hẹn lại, không dùng `Timer.periodic`?**
Để mỗi lần chớp cách nhau ngẫu nhiên 3–6 giây. Mọi `Timer` đều bị `cancel()` trong `dispose()`, nếu không thì sau khi thoát màn hình nó vẫn chạy và gọi `setState` trên màn đã hủy.


**`pub.dev` là gì? Thêm thư viện thế nào?**
pub.dev là kho thư viện chính thức của Dart/Flutter. Thêm bằng `flutter pub add tên_gói`; lệnh này ghi vào `pubspec.yaml` (khoảng phiên bản, ví dụ `^5.11.1`) và `pubspec.lock` (phiên bản đã khóa thật sự) rồi tải về. Đợt này thêm `lottie`, `dio`, `json_annotation`, và hai gói chỉ dùng lúc phát triển là `build_runner`, `json_serializable` (nằm ở `dev_dependencies`, không vào app).

**`dio` khác gì gói `http`? Gọi API ngày lễ thế nào?**
`dio` là thư viện gọi HTTP có sẵn timeout, bắt lỗi theo trạng thái (404 → `DioException`) và tự giải mã JSON. `Dio().get('https://date.nager.at/api/v3/PublicHolidays/2026/VN')` trả về `List` các Map; mỗi Map đưa vào `Holiday.fromJson`. App chỉ gửi **năm**, không gửi lịch của người dùng. Lỗi mạng hoặc API không có thì dùng file `assets/holidays_vn.json` cùng định dạng.

**Vì sao ngày lễ lấy từ file dự phòng *và* API?**
Khi thử bằng `curl`, API này chỉ trả 4 ngày cho Việt Nam (Tết dương lịch, 30/4, 1/5, 2/9), thiếu Tết Nguyên đán và Giỗ Tổ. Nên app lấy file dự phòng làm gốc rồi để API ghi đè những ngày API có. DEMO và test không gọi mạng, chỉ dùng file dự phòng.

**JSON là gì? `jsonEncode`, `jsonDecode` làm gì?**
JSON là văn bản mô tả dữ liệu (Map, List, chuỗi, số). `jsonEncode` đổi Map/List của Dart thành chuỗi; `jsonDecode` làm ngược lại (ra `Map<String, dynamic>` hoặc `List`). Sao lưu lịch = `jsonEncode({'version': 1, 'schedules': [toMap() của từng lịch]})`. Khôi phục = `jsonDecode`, rồi mỗi dòng đi qua `ScheduleItem.fromMap` trong `try/catch`; dòng nào thiếu trường, sai kiểu, ngày hỏng, kết thúc trước bắt đầu thì bị bỏ và đếm vào "bỏ Y dòng sai".

**`json_serializable` làm gì? Sao chỉ dùng cho `Holiday`?**
Thay vì viết tay `fromJson`/`toJson`, ta ghi `@JsonSerializable()` lên class rồi chạy `dart run build_runner build`; nó sinh file `holiday.g.dart` chứa `_$HolidayFromJson` và `_$HolidayToJson`. Đúng như Lesson 9 nên chỉ dùng cho `Holiday`; các model cũ (`ScheduleItem`, `WorkCase`) vẫn viết tay `fromMap`/`toMap` vì cần xử lý đặc biệt (UTC ↔ giờ địa phương, lớp con theo loại).

**Lottie là gì? Sao file là JSON?**
Lottie là định dạng hoạt hình vector mô tả bằng JSON (hình, màu, keyframe theo thời gian). Thư viện `lottie` đọc file và vẽ lại, nhẹ hơn video/GIF. Hai file trong `assets/lottie/` (3 chấm nảy, ngôi sao) do app tự viết tay, vẽ màu trắng rồi tô theo màu chủ đạo bằng `ColorFiltered`. Bật "giảm chuyển động" thì `animate: false`, chỉ hiện khung hình đầu.

**Vì sao `allowBackup="false"`?**
Mặc định Android cho sao lưu dữ liệu app lên đám mây của Google, kèm cả phiên đăng nhập. Tắt đi để token đăng nhập không bị chép sang nơi khác.

**Vì sao import `material_ui` thay vì `flutter/material.dart`?**
Flutter 3.50 tách Material ra gói `material_ui` và đánh dấu `flutter/material.dart` là deprecated. Các widget (Scaffold, Row, Text…) dùng y như trong lesson.

**Chọn nhanh ở màn Nhờ Yui hoạt động thế nào? Sao không gọi AI ngay khi bấm?**
Thanh chọn nhanh hỏi 7 bước theo thứ tự (việc gì + tên, ngày, giờ bắt đầu, kéo dài, ở đâu, nhắc trước, lặp lại); chọn tiết thì bỏ bước kéo dài vì tiết đã có giờ kết thúc. Mọi tính toán (bước kế tiếp, T2…CN, giờ kết thúc hôm sau, câu tóm tắt, câu gửi Yui) nằm trong các hàm thuần ở `lib/chuc_nang/c_nho_yui/quick_pick.dart`, nên test được mà không cần mở giao diện. Bấm chọn chỉ cập nhật một biến `pick` bằng `setState`; chỉ khi bấm **Gửi cho Yui** mới ghép thành câu đầy đủ ("từ 06:45 tới 09:00") rồi gọi `Assistant.ask`, như khi gõ tay. Yui hỏi lại thì thanh hiện nút của bước còn thiếu, người dùng bấm rồi gửi tiếp.

**Vì sao ô nhập vẫn luôn thấy dù chữ lớn hoặc bàn phím mở?**
Phần dưới màn Nhờ Yui bọc trong `ConstrainedBox` tối đa 60% chiều cao: ô nhập cố định ở đáy, còn thanh chọn nhanh nằm trong `SingleChildScrollView` nên tự cuộn khi hết chỗ. Nhờ vậy không tràn ở bề rộng 360 và chữ x2 (có test).
