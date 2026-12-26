# Sơ đồ đồ án Yui Lịch

Sinh viên: Hà Xuân Chiến, MSSV 2380612351. Môn Lập trình trên thiết bị di động.
Các sơ đồ viết bằng Mermaid, GitHub tự vẽ khi mở file này. Muốn xem trong VS Code, cài extension **Markdown Preview Mermaid Support**.

Mục lục: [1. Kiến trúc](#1-kiến-trúc-tổng-quan) · [2. Luồng màn hình](#2-luồng-màn-hình) · [3. Luồng Nhờ Yui](#3-luồng-nhờ-yui) · [4. Dữ liệu](#4-dữ-liệu) · [5. Lớp model](#5-lớp-model) · [6. Cây thư mục](#6-cây-thư-mục-theo-thứ-tự-nên-đọc) · [7. Tính năng → Lesson → file](#7-tính-năng--lesson--file)

## 1. Kiến trúc tổng quan

```mermaid
flowchart LR
  subgraph Phone["Điện thoại Android"]
    App["App Flutter Yui Lịch<br/>setState + callback"]
    Noti["Thông báo nhắc lịch<br/>flutter_local_notifications"]
    Fallback["assets/holidays_vn.json<br/>ngày lễ dự phòng"]
  end
  subgraph SB["Supabase"]
    Auth["Auth<br/>email + mật khẩu"]
    DB[("Database + RLS<br/>schedules, cases,<br/>case_messages, user_settings")]
    EF["Edge Function<br/>ai-schedule"]
  end
  Gemini["Google Gemini"]
  Holiday["API ngày lễ<br/>date.nager.at"]

  App -- "đăng nhập, đăng ký" --> Auth
  App -- "đọc và ghi lịch, vụ, cài đặt<br/>kèm token đăng nhập" --> DB
  App -- "gửi câu của người dùng" --> EF
  EF -- "kiểm tra token" --> Auth
  EF -- "hỏi, nhận JSON lịch" --> Gemini
  App -- "dio GET, chỉ gửi năm" --> Holiday
  App -. "lỗi mạng thì đọc file" .-> Fallback
  App -- "đặt báo thức trước giờ" --> Noti
```

App Flutter là nơi duy nhất người dùng thao tác. Dữ liệu thật nằm trong Supabase: Auth lo đăng nhập, Database có Row Level Security nên mỗi người chỉ đọc và ghi dòng của chính mình.
Khóa Gemini chỉ nằm trong Secrets của Edge Function `ai-schedule`, không nằm trong app. Function này không ghi database, chỉ trả đề xuất về cho app.
Ngày lễ lấy bằng `dio` từ API công khai (chỉ gửi năm), lỗi mạng thì dùng file dự phòng. Nhắc lịch do Android tự bắn nên vẫn báo khi app đã đóng.

## 2. Luồng màn hình

```mermaid
flowchart TD
  Start(["Mở app"]) --> Check{"Có phiên đăng nhập<br/>hoặc chạy DEMO?"}
  Check -- "chưa" --> Login["Đăng nhập / Đăng ký"]
  Login -- "Quên mật khẩu" --> Reset["Quên mật khẩu<br/>gửi email, dán liên kết"]
  Reset --> Login
  Login -- "thành công" --> Home
  Check -- "rồi" --> Home

  subgraph Home["Màn chính, 3 tab"]
    direction LR
    TabLich["Tab Lịch"]
    TabViec["Tab Công việc"]
    TabCaiDat["Tab Cài đặt"]
  end

  TabLich --> Form["Form lịch<br/>thêm, sửa, xóa"]
  TabLich --> Search["Tìm kiếm"]
  TabLich --> Yui["Nhờ Yui<br/>chọn nhanh hoặc gõ"]
  Yui -- "Sửa thẻ đề xuất" --> Form
  TabViec --> Case["Chi tiết vụ<br/>tin nhắn, ETA, report"]
  TabCaiDat --> Links["Liên kết và thông tin"]
  TabCaiDat --> Backup["Sao lưu / Khôi phục JSON"]
  TabCaiDat -- "Đăng xuất" --> Login
```

Màn `main.dart` chọn màn đầu tiên: có phiên đăng nhập (hoặc chạy bản DEMO) thì vào màn chính, chưa có thì vào Đăng nhập. Màn chính có 3 tab, mỗi tab mở các màn con bằng `Navigator.push` và quay về bằng `pop`.
Nhờ Yui trả về thẻ lịch đề xuất; bấm Sửa thì mở lại đúng Form lịch với dữ liệu điền sẵn. Đăng xuất hủy các nhắc rồi về màn Đăng nhập.

## 3. Luồng Nhờ Yui

```mermaid
sequenceDiagram
  actor U as Người dùng
  participant A as App Flutter
  participant F as Edge Function ai-schedule
  participant G as Gemini
  participant D as Supabase Database

  U->>A: Bấm chọn nhanh từng bước, hoặc gõ tự do
  Note over A: quick_pick là hàm thuần, chưa gọi AI
  U->>A: Gửi cho Yui
  A->>F: functions.invoke, kèm token đăng nhập và giờ hiện tại
  F->>F: Kiểm tra đã đăng nhập chưa
  F->>G: Câu của người dùng, tối đa 20 tin gần nhất
  G-->>F: JSON các lịch đề xuất
  F->>F: Kiểm tra lại, bỏ ngày không có thật, hai giờ bằng nhau
  alt Còn thiếu thông tin
    F-->>A: Danh sách rỗng và câu hỏi lại
    A-->>U: Yui hỏi lại, hiện nút của bước còn thiếu
  else Đủ thông tin
    F-->>A: Lời Yui và các thẻ đề xuất
    A-->>U: Thẻ lịch, báo trùng giờ nếu có
    U->>A: Sửa, Bỏ hoặc bấm Lưu
    A->>D: addSchedules, một lần ghi cho tất cả thẻ
    D-->>A: Thành công
    A-->>U: Về màn Lịch
  end
```

Các nút chọn nhanh chỉ ghép thành một câu tiếng Việt đầy đủ (có "từ 06:45 tới 09:00"), việc gọi AI chỉ xảy ra khi bấm Gửi cho Yui. Edge Function kiểm tra đăng nhập trước khi hỏi Gemini để người lạ không dùng hết lượt miễn phí.
AI không bao giờ tự lưu: app chỉ ghi vào database sau khi người dùng bấm Lưu, và ghi một lần cho tất cả thẻ.

## 4. Dữ liệu

```mermaid
erDiagram
  AUTH_USERS ||--o{ SCHEDULES : "sở hữu"
  AUTH_USERS ||--o{ CASES : "sở hữu"
  AUTH_USERS ||--o{ CASE_MESSAGES : "sở hữu"
  AUTH_USERS ||--o| USER_SETTINGS : "có một dòng"
  CASES ||--o{ CASE_MESSAGES : "gồm"

  AUTH_USERS {
    uuid id PK
    text email
  }
  SCHEDULES {
    uuid id PK
    uuid user_id FK "database tự điền"
    text kind "study, exam, shift, personal"
    text title
    text place
    text note
    timestamptz starts_at "lưu UTC"
    timestamptz ends_at "lưu UTC"
    int remind_minutes "null là không nhắc"
    uuid series_id "chung cho các tuần lặp"
  }
  CASES {
    uuid id PK
    uuid user_id FK
    text driver
    text summary
    text owner
    boolean seen
    timestamptz eta_at
    timestamptz submitted_at
    timestamptz closed_at "null là đang mở"
  }
  CASE_MESSAGES {
    uuid id PK
    uuid user_id FK
    uuid case_id FK
    text source
    text body "1 đến 6000 ký tự"
    timestamptz received_at
  }
  USER_SETTINGS {
    uuid user_id PK
    text theme "system, light, dark"
    bigint color
    text background "none, mist, dusk"
  }
```

Cả 4 bảng bật Row Level Security với một luật `own_rows`: chỉ đọc và ghi được dòng có `user_id` bằng người đăng nhập. Cột `user_id` có `default auth.uid()` nên app không gửi `user_id` khi thêm dòng.
Giờ lưu UTC, hiện ra thì đổi sang giờ địa phương. Lặp hằng tuần là nhiều dòng `schedules` dùng chung `series_id`, nhờ đó xóa được cả chuỗi hoặc từ lịch này trở đi bằng một lệnh.

## 5. Lớp model

```mermaid
classDiagram
  class Remindable {
    <<mixin>>
    +DateTime startsAt
    +int? remindMinutes
    +DateTime? remindAt
  }
  class ScheduleItem {
    <<abstract>>
    +String id
    +String title
    +String place
    +String note
    +DateTime startsAt
    +DateTime endsAt
    +String? seriesId
    +ScheduleKind kind
    +toMap() Map
    +fromMap(Map) ScheduleItem
    +overlaps(ScheduleItem) bool
  }
  class StudyEvent
  class ExamEvent
  class WorkShift
  class PersonalEvent
  Remindable <|.. ScheduleItem : with
  ScheduleItem <|-- StudyEvent
  ScheduleItem <|-- ExamEvent
  ScheduleItem <|-- WorkShift
  ScheduleItem <|-- PersonalEvent

  class AppStore {
    <<abstract>>
    +loadSchedules() Future
    +addSchedules(List) Future
    +updateSchedule(ScheduleItem) Future
    +deleteSchedule(String) Future
    +deleteSeries(String) Future
    +loadCases() Future
    +createCase() Future
    +loadSettings() Future
    +saveSettings(UserSettings) Future
  }
  class MemoryStore {
    dữ liệu mẫu, cho DEMO và test
  }
  class SupabaseStore {
    đọc và ghi Supabase
  }
  AppStore <|.. MemoryStore
  AppStore <|.. SupabaseStore
  AppStore ..> ScheduleItem : dùng
```

`ScheduleItem` là lớp trừu tượng vì không có "lịch chung chung", chỉ có học, thi, ca làm, cá nhân; 4 lớp con chỉ khai báo `kind`. Mixin `Remindable` thêm khả năng tính giờ nhắc.
`AppStore` là lớp trừu tượng có hai cách cài: giao diện chỉ biết `AppStore` nên chạy được cả bằng `MemoryStore` (DEMO, test) lẫn `SupabaseStore` (bản thật).

## 6. Cây thư mục, theo thứ tự nên đọc

Đọc từ trên xuống: model và dữ liệu trước (Lesson 2, 3), rồi logic (services), rồi giao diện (Lesson 4, 5, 6), cuối cùng là phần thư viện thêm (Lesson 8, 9).

| # | File | Làm gì | Lesson |
|---|---|---|---|
| 1 | `lib/main.dart` | Khởi động, theme, chọn màn đăng nhập hay màn chính | 1, 3, 5, 6 |
| 2 | `lib/config.dart` | URL và khóa công khai Supabase, cờ DEMO | 2 |
| 3 | `lib/models/schedule_item.dart` | `ScheduleItem` abstract + 4 lớp con + mixin `Remindable`, giờ kết thúc, trùng giờ, lặp tuần | 2, 3 |
| 4 | `lib/models/work_case.dart` | `WorkCase`, `CaseMessage` | 2, 3 |
| 5 | `lib/models/profile.dart` | `Profile` (họ tên, MSSV), `fromMap`/`toMap` viết tay | 2, 3 |
| 6 | `lib/models/holiday.dart` (+ `holiday.g.dart`) | Ngày lễ, `fromJson`/`toJson` sinh bằng `json_serializable` | 9 |
| 7 | `lib/data/app_store.dart` | `abstract AppStore` | 3 |
| 8 | `lib/data/memory_store.dart` | Dữ liệu mẫu trong bộ nhớ (DEMO, test) | 3 |
| 9 | `lib/data/supabase_store.dart` | Đọc/ghi Supabase, đổi lỗi sang tiếng Việt | 3 |
| 10 | `lib/services/eta.dart` | Đọc ETA từ tin nhắn | 2, 3 |
| 11 | `lib/services/reminders.dart` | Thông báo nhắc lịch và ETA | 3 |
| 12 | `lib/services/yui_says.dart` | Hàm thuần: câu Yui nói trong bong bóng | 2, 3 |
| 13 | `lib/services/quick_pick.dart` | Hàm thuần: bước kế, ngày T2…CN, ghép câu gửi Yui | 2, 3 |
| 14 | `lib/services/assistant.dart` | `abstract Assistant`, gọi Edge Function, đổi JSON của AI thành lịch | 3 |
| 15 | `lib/services/holidays.dart` | Lấy ngày lễ bằng `dio`, có file dự phòng | 8, 9 |
| 16 | `lib/services/backup.dart` | Sao lưu và khôi phục lịch bằng JSON | 9 |
| 17 | `lib/screens/chung/ui.dart` | Nhãn, màu, định dạng ngày giờ, báo lỗi dùng chung | 2, 4, 5 |
| 18 | `lib/screens/chung/yui_lottie.dart` | Hoạt hình Lottie, tôn trọng "giảm chuyển động" | 6, 8 |
| 19 | `lib/screens/a_dang_nhap/login_screen.dart` | Đăng nhập, dòng "Chưa có tài khoản? Đăng ký" | 3, 4, 5, 6 |
| 20 | `lib/screens/a_dang_nhap/signup_screen.dart` | Đăng ký: họ tên, MSSV, email, mật khẩu hai lần, kiểm tra từng ô | 3, 4, 5 |
| 21 | `lib/screens/a_dang_nhap/password_field.dart` | Ô mật khẩu có nút hiện/ẩn | 4, 5 |
| 22 | `lib/screens/a_dang_nhap/reset_password_screen.dart` | Quên mật khẩu | 3, 5 |
| 23 | `lib/screens/a_dang_nhap/yui_face.dart` | Mặt Yui nhìn theo con trỏ, nhắm mắt, tự chớp mắt, thở nhẹ | 4, 5, 6 |
| 24 | `lib/screens/b_lich/home_screen.dart` | Màn chính: tải dữ liệu, 3 tab, đặt lại nhắc | 3, 4, 5 |
| 25 | `lib/screens/b_lich/calendar_screen.dart` | Tab Lịch: tuần/tháng, thẻ Tiếp theo, ngày lễ | 4, 5, 6 |
| 26 | `lib/screens/b_lich/schedule_form.dart` | Thêm/sửa/xóa lịch, điền nhanh theo tiết, trùng giờ | 3, 4, 5 |
| 27 | `lib/screens/b_lich/search_screen.dart` | Tìm kiếm bỏ dấu tiếng Việt | 2, 4, 5 |
| 28 | `lib/screens/c_nho_yui/assistant_screen.dart` | Màn Nhờ Yui: chat, thẻ đề xuất, lưu một lần | 3, 4, 5, 8 |
| 29 | `lib/screens/c_nho_yui/quick_pick_bar.dart` | Thanh chọn nhanh theo bước | 4, 5 |
| 30 | `lib/screens/d_cong_viec/work_screen.dart` | Tab Công việc: danh sách vụ, lọc, tạo vụ | 3, 4, 5 |
| 31 | `lib/screens/d_cong_viec/case_detail_screen.dart` | Chi tiết vụ: tin, ETA, report, đóng/mở lại | 3, 4, 5 |
| 32 | `lib/screens/e_cai_dat/settings_screen.dart` | Cài đặt: thẻ Hồ sơ, giao diện, sao lưu/khôi phục, đăng xuất | 4, 5, 6, 9 |
| 33 | `lib/screens/e_cai_dat/links_screen.dart` | Liên kết và thông tin app | 3, 4, 8 |
| 34 | `lib/links.dart` | Danh sách `AppLink` (thêm link chỉ cần thêm một dòng) | 2, 8 |
| 35 | `assets/` | `yui.png`, ảnh nền, font Roboto, `holidays_vn.json`, `lottie/*.json` | 6, 8 |
| 36 | `supabase/schema.sql`, `supabase/functions/ai-schedule/` | Bảng + RLS, Edge Function gọi Gemini | — |
| 37 | `test/` | `logic/`, `a_dang_nhap/`, `b_lich/`, `c_nho_yui/`, `d_cong_viec/`, `e_cai_dat/`, `chung/`, `test_helpers.dart` | — |

Thư mục `lib/screens/` chia theo chức năng, chữ cái đầu cho biết thứ tự dùng trong app: a đăng nhập, b lịch, c nhờ Yui, d công việc, e cài đặt, `chung` là phần dùng chung. Thư mục `test/` chia y như vậy.

## 7. Tính năng → Lesson → file

Nội dung từng Lesson theo `CLAUDE.md` và `SKILLS.md`: 2 là class/enum/List/switch, 3 là abstract/kế thừa/mixin/async, 4 là các widget cơ bản, 5 là Stateless/Stateful/setState/Navigator, 6 là assets và chạm, 8 là thư viện pub.dev, 9 là JSON và REST. **Lesson 1 và 7 chưa có mô tả trong hai file đó**, nên ở Lesson 1 chỉ ghi phần khởi tạo project (cần Chiến kiểm lại), Lesson 7 chưa gắn tính năng nào.

| Tính năng | Lesson | File |
|---|---|---|
| Tạo project, `runApp`, `MaterialApp`, theme | 1 | `lib/main.dart`, `pubspec.yaml` |
| enum loại lịch, `List`, `switch` đổi loại → nhãn/biểu tượng | 2 | `schedule_item.dart`, `lib/screens/chung/ui.dart` |
| Điền nhanh theo tiết (`const periodTimes`) | 2 | `lib/models/schedule_item.dart` |
| Ca qua đêm, lặp tuần, kiểm tra trùng giờ | 2, 3 | `schedule_item.dart` (`computeEnd`, `weeklySeries`, `conflictsOf`) |
| Chuỗi lặp `seriesId`, xóa "chỉ lịch này / từ đây / cả chuỗi" | 2, 3 | `schedule_item.dart`, `schedule_form.dart`, `app_store.dart` |
| Tìm kiếm bỏ dấu tiếng Việt (`foldText`) | 2 | `lib/screens/b_lich/search_screen.dart` |
| Đọc ETA từ tin nhắn (regex) | 2, 3 | `lib/services/eta.dart` |
| Câu Yui nói: hàm thuần `yuiSays` | 2, 3 | `lib/services/yui_says.dart` |
| Chọn nhanh: hàm thuần `QuickPick`, tính ngày T2…CN, ghép câu | 2, 3 | `lib/services/quick_pick.dart` |
| 4 loại lịch kế thừa `ScheduleItem` (abstract), mixin `Remindable` | 3 | `lib/models/schedule_item.dart` |
| Kho dữ liệu: `abstract AppStore` + `MemoryStore` + `SupabaseStore` | 3 | `lib/data/` |
| `async/await`, `Future`, kiểm tra `mounted`, lỗi tiếng Việt | 3 | `supabase_store.dart`, mọi màn hình |
| Trợ lý AI: `abstract Assistant`, `SupabaseAssistant`, `DemoAssistant` | 3 | `lib/services/assistant.dart` |
| Thông báo nhắc lịch (app đóng vẫn báo) | 3 | `lib/services/reminders.dart`, `android/app/src/main/AndroidManifest.xml` |
| Đăng nhập, đăng ký, quên mật khẩu (Supabase Auth) | 3, 5 | `lib/screens/a_dang_nhap/` |
| Container, Row, Column, Stack, Text, Image, Button, Icon | 4 | `calendar_screen.dart`, `work_screen.dart`, `home_screen.dart` |
| Thanh chọn nhanh: `Wrap`, nút ≥ 40, `showDatePicker`, `showTimePicker` | 4, 5 | `lib/screens/c_nho_yui/quick_pick_bar.dart` |
| `StatelessWidget` / `StatefulWidget`, `setState`, `initState`/`dispose` | 5 | mọi màn hình trong `lib/screens/` |
| `Navigator.push` / `pop` (form, chi tiết vụ, Nhờ Yui) | 5 | `calendar_screen.dart`, `work_screen.dart` |
| Truyền callback giữa các màn (`onChanged`) | 5 | `home_screen.dart` và các tab |
| Hiện/ẩn mật khẩu | 5 | `password_field.dart` |
| Giảm chuyển động (`MediaQuery.disableAnimationsOf`) | 5 | `calendar_screen.dart`, `yui_lottie.dart` |
| `Timer`: chớp mắt, cập nhật câu Yui (hủy ở `dispose`) | 3, 5 | `calendar_screen.dart` |
| Assets (ảnh, font) khai báo trong `pubspec.yaml` | 6 | `pubspec.yaml`, `assets/` |
| Tương tác chạm (`InkWell`, chọn ngày, chọn màu) | 6 | `calendar_screen.dart`, `settings_screen.dart` |
| Yui nhìn theo con trỏ, nhắm/mở mắt (`Listener`, `FocusNode`) | 4, 5, 6 | `login_screen.dart`, `yui_face.dart` |
| Theme sáng/tối, màu, ảnh nền, lưu `user_settings` | 4, 5 | `lib/main.dart`, `settings_screen.dart` |
| Thêm thư viện từ pub.dev (`flutter pub add`, `pubspec.lock`) | 8 | `pubspec.yaml` |
| Hoạt hình Lottie từ file JSON trong assets | 8 | `lib/screens/chung/yui_lottie.dart`, `assets/lottie/` |
| Mở link ngoài app, sao chép (`url_launcher`, `Clipboard`) | 8 | `lib/screens/e_cai_dat/links_screen.dart`, `lib/links.dart` |
| Gọi REST API bằng `dio`, dự phòng khi lỗi mạng | 8, 9 | `lib/services/holidays.dart`, `assets/holidays_vn.json` |
| Model `Holiday` bằng `json_serializable` + `build_runner` | 9 | `lib/models/holiday.dart`, `holiday.g.dart` |
| `jsonEncode` / `jsonDecode`: sao lưu và khôi phục lịch | 9 | `lib/services/backup.dart`, `settings_screen.dart` |
| Ngày lễ trên lịch, Yui nói "Mai là … nè!" và khi xem ngày lễ | 2, 9 | `calendar_screen.dart`, `yui_says.dart` |

Ngoài lesson (đã ghi ở đầu file tương ứng): `CustomPaint` vẽ mắt Yui (`yui_face.dart`), `AnimatedSwitcher` đổi ngày (`calendar_screen.dart`).
