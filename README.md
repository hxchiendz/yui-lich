# Yui Lịch

App quản lý và tạo lịch (Flutter, Android) cho môn Lập trình trên thiết bị di động.
Sinh viên: Hà Xuân Chiến, MSSV 2380612351.

Gồm 2 phần: **Lịch** (lịch học, lịch thi, ca làm, cá nhân, có nhắc) và **Công việc** (vụ của tài xế, ETA). Đăng nhập bằng email qua Supabase.

## Cách chạy trong VS Code

1. Cài Flutter SDK, mở thư mục `YuiLich` trong VS Code, cài extension **Flutter** và **Dart**.
2. Mở terminal: `flutter pub get`.
3. Bật máy ảo Android (Ctrl+Shift+P → *Flutter: Launch Emulator*), hoặc cắm điện thoại.
4. **Bản DEMO** (không cần mạng, không cần đăng nhập, có dữ liệu mẫu quanh hôm nay):
   `flutter run --dart-define=DEMO=true`
5. **Bản thật** (đăng nhập Supabase): `flutter run`. Nút "Nhờ Yui" ở bản này gọi Edge Function `ai-schedule`, cần khóa Gemini đã cài trong Secrets của Supabase (không nằm trong app). Ở bản DEMO, "Nhờ Yui" dùng trợ lý mẫu có sẵn: câu đầu Yui hỏi lại, câu sau ra lịch.
6. Kiểm tra: `flutter analyze` và `flutter test`.
7. Sau khi sửa model `Holiday` (`lib/models/holiday.dart`): `dart run build_runner build --delete-conflicting-outputs` để sinh lại `holiday.g.dart`. File `.g.dart` đã nằm sẵn trong thư mục nên chạy app không cần bước này.

Muốn bấm F5 trong VS Code với bản DEMO: tạo `.vscode/launch.json` có `"args": ["--dart-define=DEMO=true"]`.

## Các màn hình

| Màn hình | File | Mô tả |
|---|---|---|
| Đăng nhập | `lib/screens/login_screen.dart` | Email + mật khẩu, Đăng nhập / Đăng ký, lỗi tiếng Việt. Yui nhìn theo con trỏ, nhìn xuống khi gõ email, nhắm mắt khi gõ mật khẩu đang ẩn |
| Ô mật khẩu | `lib/screens/password_field.dart` | Ô nhập có nút hiện/ẩn mật khẩu, dùng ở màn đăng nhập và màn quên mật khẩu |
| Mặt Yui | `lib/screens/yui_face.dart` | Vẽ đôi mắt (mở, nhìn theo hướng, nhắm) đè lên ảnh `yui.png` |
| Quên mật khẩu | `lib/screens/reset_password_screen.dart` | Gửi email đặt lại, dán liên kết trong email, nhập mật khẩu mới |
| Màn chính | `lib/screens/home_screen.dart` | Tải dữ liệu, 3 tab, huy hiệu số vụ đang mở, ảnh nền |
| Lịch (tab 1) | `lib/screens/calendar_screen.dart` | Chuyển Tuần/Tháng (chấm đỏ nếu có lịch thi), đổi ngày bằng chạm/vuốt/mũi tên có animation trượt, thẻ "Tiếp theo" có Yui nói và nhìn theo, trục thời gian, nút "+" và "Nhờ Yui" |
| Tìm kiếm | `lib/screens/search_screen.dart` | Tìm theo tên, địa điểm, ghi chú; không cần gõ dấu; sắp tới xếp trước, đã qua xếp sau |
| Nhờ Yui (trợ lý AI) | `lib/screens/assistant_screen.dart` | Chat với Yui, thẻ lịch đề xuất (Sửa/Bỏ), báo trùng giờ, nút "Lưu N lịch". AI không tự lưu |
| Thêm/sửa lịch | `lib/screens/schedule_form.dart` | Loại, giờ, qua đêm, điền nhanh theo tiết, nhắc, lặp tuần, báo trùng giờ, xóa |
| Công việc (tab 2) | `lib/screens/work_screen.dart` | Lọc Đang mở / Đã đóng, chấm đỏ-vàng-xanh, nhãn Ưu tiên, tạo vụ |
| Chi tiết vụ | `lib/screens/case_detail_screen.dart` | Tin nhắn, ETA, nộp report, đóng/mở lại/xóa |
| Cài đặt (tab 3) | `lib/screens/settings_screen.dart` | Sáng/tối/hệ thống, 4 màu, 2 ảnh nền, **Sao lưu lịch**, **Khôi phục từ JSON**, Liên kết & thông tin, đăng xuất |
| Liên kết & thông tin | `lib/screens/links_screen.dart`, `lib/links.dart` | Danh sách link (Sao chép / Mở bằng trình duyệt), phiên bản app, DEMO hay Supabase, email đang đăng nhập. Không hiện khóa nào |
| Hoạt hình Lottie | `lib/screens/yui_lottie.dart`, `assets/lottie/` | 3 chấm nảy khi Yui đang nghĩ, ngôi sao lấp lánh ở màn trống và sau khi lưu lịch AI; giảm chuyển động thì đứng yên |

Ảnh chụp máy ảo nằm trong thư mục `anh_chup/`.

## Tính năng → Lesson → File

| Tính năng | Lesson | File |
|---|---|---|
| 4 loại lịch kế thừa `ScheduleItem` (abstract) | 3 | `lib/models/schedule_item.dart` |
| Mixin `Remindable` tính giờ nhắc | 3 | `lib/models/schedule_item.dart` |
| enum loại lịch, `List`, `switch` đổi loại → nhãn/biểu tượng | 2 | `schedule_item.dart`, `lib/screens/ui.dart` |
| Ca qua đêm, lặp tuần, kiểm tra trùng giờ | 2, 3 | `schedule_item.dart` (`computeEnd`, `weeklySeries`, `conflictsOf`) |
| Điền nhanh theo tiết (`const periodTimes`) | 2 | `schedule_item.dart` |
| Vụ công việc, từ khóa ưu tiên (regex) | 2, 3 | `lib/models/work_case.dart` |
| Đọc ETA từ tin nhắn | 2, 3 | `lib/services/eta.dart` |
| Kho dữ liệu: `abstract AppStore` + 2 cách cài | 3 | `lib/data/app_store.dart`, `memory_store.dart`, `supabase_store.dart` |
| `async/await`, `Future`, báo lỗi tiếng Việt | 3 | `supabase_store.dart`, các màn hình |
| Thông báo nhắc lịch (app đóng vẫn báo) | 3 | `lib/services/reminders.dart` + `android/app/src/main/AndroidManifest.xml` |
| Giao diện: Container, Row, Column, Stack, Text, Image, Button, Icon | 4 | `calendar_screen.dart`, `work_screen.dart`, `home_screen.dart`… |
| `StatelessWidget` / `StatefulWidget`, `setState`, `initState`/`dispose` | 5 | mọi màn hình trong `lib/screens/` |
| `Navigator.push` / `pop` (mở form, chi tiết vụ) | 5 | `calendar_screen.dart`, `work_screen.dart`, `schedule_form.dart` |
| Truyền callback giữa các màn (`onChanged`, `onSettings`) | 5 | `home_screen.dart` và các tab |
| Yui nhắm/mở mắt, nhìn theo con trỏ (`FocusNode`, `Listener`, `TweenAnimationBuilder`) | 4, 5, 6 | `login_screen.dart`, `yui_face.dart` |
| Vẽ đôi mắt bằng `CustomPaint` (**ngoài lesson**, xem câu hỏi bên dưới) | — | `yui_face.dart` |
| Hiện/ẩn mật khẩu | 5 | `password_field.dart` |
| Quên mật khẩu: gửi email → dán liên kết → đổi mật khẩu | 3, 5 | `reset_password_screen.dart` |
| Assets (ảnh, font) khai báo trong pubspec | 6 | `pubspec.yaml`, `assets/` |
| Tương tác chạm (`InkWell`, chọn ngày, chọn màu) | 6 | `calendar_screen.dart`, `settings_screen.dart` |
| Theme sáng/tối, màu, ảnh nền, lưu `user_settings` | 4, 5 | `lib/main.dart`, `settings_screen.dart` |
| Chuỗi lặp: `seriesId` (UUID v4 từ `Random.secure()`), xóa "chỉ lịch này / từ đây trở đi / cả chuỗi" | 2, 3 | `schedule_item.dart` (`newUuid`, `weeklySeries`), `schedule_form.dart`, `app_store.dart` (`deleteSeries`) |
| Xem tháng, đổi tháng không nhảy cóc (`addMonths`) | 2, 4, 5 | `calendar_screen.dart`, `ui.dart` |
| Tìm kiếm bỏ dấu tiếng Việt (`foldText`) | 2 | `search_screen.dart` |
| Animation đổi ngày bằng `AnimatedSwitcher` + `SlideTransition` + `FadeTransition` (**ngoài lesson**) | — | `calendar_screen.dart` |
| Giảm chuyển động (`MediaQuery.disableAnimationsOf`) | 5 | `calendar_screen.dart` |
| `Timer` hẹn giờ: chớp mắt, nhìn thẳng lại sau 1,5 giây, cập nhật câu mỗi 30 giây (hủy ở `dispose`) | 3, 5 | `calendar_screen.dart` |
| Câu Yui nói: hàm thuần `yuiSays` (if theo thứ tự ưu tiên) | 2, 3 | `lib/services/yui_says.dart` |
| Trợ lý AI: `abstract Assistant`, `SupabaseAssistant` (gọi Edge Function), `DemoAssistant` | 3 | `lib/services/assistant.dart` |
| Đổi JSON của AI thành lịch (`proposalFromJson`), báo trùng giờ giữa các lịch đề xuất | 2, 3 | `assistant.dart` |
| Màn chat, thẻ đề xuất, lưu một lần ghi | 4, 5 | `assistant_screen.dart` |
| Thêm thư viện từ pub.dev (`flutter pub add`, `pubspec.yaml`, `pubspec.lock`) | 8 | `pubspec.yaml` |
| Hoạt hình Lottie từ file JSON trong assets | 8 | `lib/screens/yui_lottie.dart`, `assets/lottie/*.json` |
| Mở link ngoài app, sao chép (`url_launcher`, `Clipboard`) | 8 | `lib/screens/links_screen.dart`, `lib/links.dart` |
| Gọi REST API bằng `dio` (GET, timeout, bắt lỗi), dự phòng khi lỗi mạng | 8, 9 | `lib/services/holidays.dart`, `assets/holidays_vn.json` |
| Model `Holiday` sinh `fromJson`/`toJson` bằng `json_serializable` + `build_runner` | 9 | `lib/models/holiday.dart`, `holiday.g.dart` |
| `jsonEncode` / `jsonDecode`: sao lưu và khôi phục lịch, kiểm tra từng dòng | 9 | `lib/services/backup.dart`, `settings_screen.dart` |
| Ngày lễ trên lịch (chữ số đỏ, dòng 🎉) và luật "Mai là … nè!" của Yui | 2, 9 | `calendar_screen.dart`, `yui_says.dart` |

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
`lib/services/eta.dart` dùng regex tìm "ETA 18:30", "ETA 6:30 PM", "ETA in 25 minutes". App chỉ **đề xuất**, người dùng duyệt mới đặt nhắc. Giờ đã qua trong ngày hiểu là hôm sau. Nếu tin ghi múi giờ khác (PT, CT, ET, UTC) thì app không tự đoán mà để người dùng chọn giờ.

**`MemoryStore` và `SupabaseStore` khác nhau gì?**
Cùng cài đặt `AppStore`, nên giao diện không cần biết dữ liệu ở đâu. `MemoryStore` dùng cho DEMO và test (không cần mạng), `SupabaseStore` dùng khi đăng nhập thật.

**Yui nhắm mắt khi gõ mật khẩu hoạt động thế nào?**
Ô mật khẩu có một `FocusNode`. Mỗi lần ô được chọn hoặc bỏ chọn, màn đăng nhập gọi `setState`. Yui nhắm mắt khi `mật khẩu đang ẩn && ô mật khẩu đang được chọn`. Bấm nút "Hiện mật khẩu" thì Yui mở mắt để người dùng nhìn thấy chữ.

**Yui nhìn theo con trỏ ra sao?**
Màn đăng nhập bọc trong `Listener` bắt vị trí chuột/ngón tay (`onPointerHover`, `onPointerDown`, `onPointerMove`). Tính vector từ tâm mặt Yui tới con trỏ, chia cho 160 rồi giới hạn độ dài tối đa là 1, truyền vào `YuiFace(look: ...)`. Khi gõ email, Yui nhìn xuống và liếc dần từ trái sang phải theo số chữ đã gõ.

**`CustomPaint` có trong lesson không?**
Không, đây là phần thêm ngoài lesson (đã ghi ở đầu file `yui_face.dart`). Lý do: ảnh `yui.png` chỉ có đôi mắt mở, nên app vẽ da che mắt cũ rồi vẽ mắt mới (mở/nhìn/nhắm). Nếu thầy hỏi: `CustomPaint` cho vẽ trực tiếp bằng `Canvas` (`drawOval`, `drawArc`); chỉ dùng cho đôi mắt, còn lại vẫn là `Stack`/`Image`/`Column` như lesson.

**Quên mật khẩu đi qua mấy bước?**
(1) Nhập email → `resetPasswordForEmail` gửi thư. (2) Dán liên kết trong thư vào app (không bấm vào liên kết, vì app chưa cấu hình mở liên kết); app lấy `token` từ liên kết bằng regex, hoặc dùng mã số nếu người dùng nhập mã. (3) `verifyOTP` xác thực, rồi `updateUser` đặt mật khẩu mới. Nếu bước đổi mật khẩu lỗi thì bấm lại không xác thực lần nữa vì liên kết chỉ dùng được một lần.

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
Hàm thuần `yuiSays(items, selectedDay, now)` ở `lib/services/yui_says.dart` kiểm tra 7 trường hợp theo thứ tự (đang diễn ra, sắp bắt đầu trong 60 phút, mai là ngày lễ, đang xem ngày khác, có thi trong 14 ngày, hôm nay còn lịch, rảnh) và trả về câu đầu tiên đúng. Số ngày tính theo ngày trên lịch chứ không theo 24 giờ. Viết thành hàm thuần nên test được, không cần mở giao diện.

**Vì sao chớp mắt dùng `Timer` hẹn một lần rồi hẹn lại, không dùng `Timer.periodic`?**
Để mỗi lần chớp cách nhau ngẫu nhiên 3–6 giây. Mọi `Timer` đều bị `cancel()` trong `dispose()`, nếu không thì sau khi thoát màn hình nó vẫn chạy và gọi `setState` trên màn đã hủy.


**`pub.dev` là gì? Thêm thư viện thế nào?**
pub.dev là kho thư viện chính thức của Dart/Flutter. Thêm bằng `flutter pub add tên_gói`; lệnh này ghi vào `pubspec.yaml` (khoảng phiên bản, ví dụ `^5.11.1`) và `pubspec.lock` (phiên bản đã khóa thật sự) rồi tải về. Đợt này thêm `lottie`, `dio`, `url_launcher`, `json_annotation`, và hai gói chỉ dùng lúc phát triển là `build_runner`, `json_serializable` (nằm ở `dev_dependencies`, không vào app).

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

**`url_launcher` cần gì thêm trên Android?**
Từ Android 11, app phải khai báo trong `AndroidManifest.xml` (`<queries>` với `VIEW` + scheme `https`) thì mới hỏi được máy có trình duyệt nào mở link. `launchUrl(..., mode: LaunchMode.externalApplication)` mở bằng trình duyệt ngoài; trả về `false` hoặc lỗi thì app báo bằng SnackBar, không crash.

**Vì sao `allowBackup="false"`?**
Mặc định Android cho sao lưu dữ liệu app lên đám mây của Google, kèm cả phiên đăng nhập. Tắt đi để token đăng nhập không bị chép sang nơi khác.

**Vì sao import `material_ui` thay vì `flutter/material.dart`?**
Flutter 3.50 tách Material ra gói `material_ui` và đánh dấu `flutter/material.dart` là deprecated. Các widget (Scaffold, Row, Text…) dùng y như trong lesson.
