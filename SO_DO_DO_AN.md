# Sơ đồ đồ án Yui Lịch

Sinh viên: Hà Xuân Chiến, MSSV 2380612351. Môn Lập trình trên thiết bị di động.
Các sơ đồ viết bằng Mermaid, GitHub tự vẽ khi mở file này. Muốn xem trong VS Code, cài extension **Markdown Preview Mermaid Support**.

Mục lục: [1. Kiến trúc](#1-kiến-trúc-tổng-quan) · [2. Luồng màn hình](#2-luồng-màn-hình) · [3. Luồng Nhờ Yui](#3-luồng-nhờ-yui) · [4. Database](#4-database) · [5. Lớp model](#5-lớp-model) · [6. Cây thư mục](#6-cây-thư-mục-mỗi-chức-năng-một-thư-mục) · [7. Tính năng → Lesson → file](#7-tính-năng--lesson--file)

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
    DB[("Database + RLS<br/>profiles, schedules, cases,<br/>case_messages, user_settings")]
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
  Login -- "Quên mật khẩu" --> Reset["Quên mật khẩu<br/>gửi email, dán liên kết<br/>hoặc mở bằng deep link"]
  Reset --> Login
  Login -- "thành công" --> Home
  Check -- "rồi" --> Home

  subgraph Home["Màn chính, 4 tab"]
    direction LR
    TabLich["Tab Lịch"]
    TabBai["Tab Bài tập"]
    TabViec["Tab Công việc"]
    TabCaiDat["Tab Cài đặt"]
  end

  TabLich --> Form["Form lịch<br/>thêm, sửa, xóa"]
  TabLich --> Search["Tìm kiếm"]
  TabLich --> Stats["Thống kê tuần"]
  TabBai --> TaskForm["Form bài tập"]
  TabCaiDat --> Stats
  TabCaiDat --> Attend["Chuyên cần"]
  Stats --> Attend
  TabLich --> Yui["Nhờ Yui<br/>chọn nhanh hoặc gõ"]
  Yui -- "Sửa thẻ đề xuất" --> Form
  TabViec --> Case["Chi tiết vụ<br/>tin nhắn, ETA, report"]
  TabCaiDat --> Backup["Sao lưu / Khôi phục JSON"]
  TabCaiDat -- "Đăng xuất" --> Login
```

Màn `main.dart` chọn màn đầu tiên: có phiên đăng nhập (hoặc chạy bản DEMO) thì vào màn chính, chưa có thì vào Đăng nhập. Màn chính có 4 tab, mỗi tab mở các màn con bằng `Navigator.push` và quay về bằng `pop`.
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
  opt Gửi kèm ảnh thời khóa biểu
    U->>A: Nút máy ảnh: Chọn file (ảnh kéo thả), thư viện, hoặc chụp
    A->>A: Kiểm tra loại ảnh và 10 MB, thu nhỏ cạnh dài 1600
  end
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

## 4. Database

Database là PostgreSQL của Supabase. File `supabase/schema.sql` ghi lại đúng những gì đã chạy trên project (chỉ để tham khảo và nộp bài, app không chạy file này).

### 4.1. Sơ đồ bảng

```mermaid
erDiagram
  AUTH_USERS ||--o| PROFILES : "1-1, xóa user thì xóa theo (cascade)"
  AUTH_USERS ||--o{ SCHEDULES : "xóa user thì xóa theo (cascade)"
  AUTH_USERS ||--o{ CASES : "xóa user thì xóa theo (cascade)"
  AUTH_USERS ||--o{ CASE_MESSAGES : "xóa user thì xóa theo (cascade)"
  AUTH_USERS ||--o| USER_SETTINGS : "xóa user thì xóa theo (cascade)"
  CASES ||--o{ CASE_MESSAGES : "gồm, xóa vụ thì xóa tin (cascade)"

  AUTH_USERS {
    uuid id PK "do Supabase Auth quản lý"
    text email
    jsonb raw_user_meta_data "full_name, student_id gửi lúc signUp"
  }
  PROFILES {
    uuid id PK "cũng là FK tới auth.users.id"
    text full_name "không null, tối đa 80 ký tự"
    text student_id "không null, tối đa 20 ký tự"
    timestamptz created_at
    timestamptz updated_at
  }
  SCHEDULES {
    uuid id PK
    uuid user_id FK "default auth.uid()"
    text kind "study, exam, shift, personal"
    text title "không rỗng"
    text place
    text note
    timestamptz starts_at "lưu UTC"
    timestamptz ends_at "lưu UTC, phải sau starts_at"
    int remind_minutes "0 đến 10080, null là không nhắc"
    uuid series_id "chung cho các tuần lặp, null là lịch lẻ"
    timestamptz created_at
  }
  CASES {
    uuid id PK
    uuid user_id FK "default auth.uid()"
    text driver "không rỗng"
    text summary
    text owner
    boolean seen
    timestamptz eta_at
    timestamptz submitted_at
    timestamptz closed_at "null là đang mở"
    timestamptz created_at
  }
  CASE_MESSAGES {
    uuid id PK
    uuid user_id FK "default auth.uid()"
    uuid case_id FK "cặp (case_id, user_id) trỏ tới cases(id, user_id)"
    text source
    text body "1 đến 6000 ký tự"
    timestamptz received_at
  }
  USER_SETTINGS {
    uuid user_id PK "cũng là FK tới auth.users.id"
    text theme "system, light, dark"
    bigint color "ARGB"
    text background "none, mist, dusk"
  }
```

- `case_messages` trỏ tới `cases` bằng **cặp** `(case_id, user_id)`, nên một tin không thể gắn vào vụ của người khác, kể cả khi biết `id` của vụ đó.
- Chỉ mục: `schedules(user_id, starts_at)`, `schedules(user_id, series_id)` (chỉ các dòng có `series_id`), `cases(user_id, created_at desc)`, `case_messages(case_id, user_id)`, `case_messages(user_id)`.
- Giờ lưu UTC (`timestamptz`), app đổi sang giờ địa phương khi hiển thị. Lặp hằng tuần là nhiều dòng `schedules` dùng chung `series_id`, nên xóa cả chuỗi hoặc "từ lịch này trở đi" bằng một lệnh.

### 4.2. Row Level Security (RLS): ai được làm gì

RLS là luật nằm trong database: dù app gửi lệnh gì, Postgres vẫn tự thêm điều kiện "chỉ dòng của người đang đăng nhập". Cả 7 bảng đều bật RLS (2 bảng mới ở mục 4.6). Người chưa đăng nhập (`anon`) không có quyền gì trên các bảng này.

| Bảng | Đọc (select) | Thêm (insert) | Sửa (update) | Xóa (delete) | Luật |
|---|---|---|---|---|---|
| `schedules` | dòng của mình | có | dòng của mình | dòng của mình | `own_rows`: `auth.uid() = user_id`, cả `using` lẫn `with check` |
| `cases` | dòng của mình | có | dòng của mình | dòng của mình | `own_rows` |
| `case_messages` | dòng của mình | có | dòng của mình | dòng của mình | `own_rows` |
| `user_settings` | dòng của mình | có (upsert) | dòng của mình | dòng của mình | `own_rows` |
| `profiles` | dòng của mình (`id = auth.uid()`) | **không** (chỉ trigger) | dòng của mình, **chỉ 3 cột** `full_name`, `student_id`, `updated_at` | **không** | `profiles_select_own`, `profiles_update_own` |

### 4.3. Trigger `handle_new_user` và bảng `profiles`

Khi đăng ký, app gọi `auth.signUp(email:, password:, data: {'full_name': ..., 'student_id': ...})`. Supabase Auth thêm một dòng vào `auth.users`, trong đó `data` được lưu ở cột `raw_user_meta_data`. Ngay sau lệnh insert đó, trigger `on_auth_user_created` chạy hàm `public.handle_new_user()`, hàm này chép họ tên và MSSV sang một dòng mới của `public.profiles` (cắt còn 80 và 20 ký tự cho đúng ràng buộc).

- **`security definer`**: hàm chạy bằng quyền của người tạo ra nó (chủ database), không phải quyền của người đang đăng ký. Cần vậy vì lúc đó người dùng chưa có phiên đăng nhập và `profiles` không cho `insert` từ app. Hàm đặt `search_path = ''` (gọi bảng bằng tên đầy đủ `public.profiles`) để không ai đánh tráo bảng cùng tên, và bị `revoke execute` nên không ai gọi trực tiếp được.
- **Vì sao app không tự insert hồ sơ**: nếu để app insert thì (1) khi đăng ký cần xác nhận email, app chưa có phiên nên RLS chặn; (2) app có thể gửi thiếu bước hoặc gửi trùng; (3) phải mở quyền insert cho client. Để trigger làm thì hồ sơ luôn có đúng một dòng cho mỗi tài khoản, và app chỉ cần `select` và `update`.
- Tài khoản tạo từ trước đã được điền sẵn một hồ sơ trống (`insert ... on conflict do nothing`).

### 4.4. Năm lệnh SQL tương đương với `supabase_flutter`

Dưới đây là lệnh SQL mà Postgres thực sự chạy cho các lời gọi trong `các file `*_data.dart`` (RLS tự thêm điều kiện `user_id = auth.uid()`, ở đây viết rõ ra cho dễ hiểu).

1. **Lấy lịch của người dùng, từng trang 1000 dòng** (`loadSchedules`):
   ```dart
   db.from('schedules').select().order('starts_at').order('id').range(0, 999);
   ```
   ```sql
   select * from public.schedules
   where user_id = auth.uid()
   order by starts_at, id
   limit 1000 offset 0;
   ```
2. **Xóa cả chuỗi lặp từ một ngày trở đi** (`deleteSeries(seriesId, from: ...)`):
   ```dart
   db.from('schedules').delete().eq('series_id', seriesId).gte('starts_at', from.toUtc().toIso8601String());
   ```
   ```sql
   delete from public.schedules
   where user_id = auth.uid()
     and series_id = '3f2b…-uuid'
     and starts_at >= '2026-12-30T00:00:00Z';
   ```
3. **Lưu cài đặt bằng upsert** (`saveSettings`):
   ```dart
   db.from('user_settings').upsert({'user_id': uid, 'theme': 'dark', 'color': 4285880200, 'background': 'mist'});
   ```
   ```sql
   insert into public.user_settings (user_id, theme, color, background)
   values (auth.uid(), 'dark', 4285880200, 'mist')
   on conflict (user_id) do update
     set theme = excluded.theme, color = excluded.color, background = excluded.background;
   ```
4. **Sửa hồ sơ** (`saveProfile`):
   ```dart
   db.from('profiles').update({'full_name': 'Hà Xuân Chiến', 'student_id': '2380612351', 'updated_at': now}).eq('id', uid);
   ```
   ```sql
   update public.profiles
   set full_name = 'Hà Xuân Chiến', student_id = '2380612351', updated_at = '2026-12-26T03:00:00Z'
   where id = auth.uid();
   ```
5. **Đếm số vụ đang mở** (số trên huy hiệu tab Công việc). App hiện đếm ngay trên danh sách đã tải (`cases.where((c) => c.isOpen)`), còn nếu muốn đếm trên máy chủ thì:
   ```dart
   db.from('cases').count().isFilter('closed_at', null);
   ```
   ```sql
   select count(*) from public.cases
   where user_id = auth.uid() and closed_at is null;
   ```

### 4.5. 12 câu thầy có thể hỏi về database

1. **RLS là gì, sao cần?** Là luật của Postgres chạy trên từng dòng. Khóa công khai nằm trong app ai cũng lấy được, nên không thể tin app; RLS ép `user_id = auth.uid()` ngay trong database, người này không đọc hay sửa được dòng người kia dù tự viết lệnh gọi API.
2. **Sao khi thêm dòng không gửi `user_id`?** Cột có `default auth.uid()`, database tự điền người đang đăng nhập. Nếu app tự gửi thì có thể gửi nhầm hoặc giả `user_id` người khác; dù vậy luật `with check` vẫn chặn, nhưng để database điền thì ít sai hơn.
3. **Khóa publishable khác khóa secret thế nào, sao để publishable trong app là an toàn?** Publishable (`sb_publishable_…`) chỉ cho phép những gì RLS cho phép, nên lộ cũng không đọc được dữ liệu người khác. Secret có quyền bỏ qua RLS, chỉ được để ở máy chủ; app này không có và không cần khóa secret.
4. **Sao lưu giờ theo UTC?** Một mốc thời gian duy nhất, không phụ thuộc múi giờ máy. Đổi máy sang múi giờ khác thì app tự hiện lại đúng giờ địa phương bằng `toLocal()`; lưu UTC bằng `toUtc().toIso8601String()`.
5. **`series_id` để làm gì?** Gắn các tuần lặp lại của một lịch vào cùng một nhóm. Nhờ đó "xóa cả chuỗi" hoặc "từ đây trở đi" là một lệnh `delete ... where series_id = ...` thay vì xóa từng dòng.
6. **Upsert là gì, sao `user_settings` dùng?** Là "có thì sửa, chưa có thì thêm" trong một lệnh (`insert ... on conflict do update`). Mỗi người chỉ có đúng một dòng cài đặt, lần đầu chưa có dòng nên phải thêm, các lần sau thì sửa.
7. **Trigger là gì?** Là hàm tự chạy khi có sự kiện trên bảng. Ở đây `on_auth_user_created` chạy sau mỗi lần thêm user mới để tạo hồ sơ (xem 4.3).
8. **Xóa tài khoản thì dữ liệu ra sao?** Mọi bảng có `user_id references auth.users(id) on delete cascade`, nên xóa user thì lịch, vụ, tin nhắn, cài đặt và hồ sơ bị xóa theo, không để lại dữ liệu mồ côi.
9. **Chỉ mục `schedules_user_series` để làm gì?** Giúp tìm các dòng cùng `series_id` của một người mà không phải quét cả bảng. Là chỉ mục "có điều kiện" (`where series_id is not null`), nên lịch lẻ không làm nó phình ra.
10. **Sao phải tải từng trang 1000 dòng?** Supabase chỉ trả tối đa 1000 dòng mỗi lần và không báo gì khi bị cắt. `fetchAll` (`lib/du_lieu/fetch_all.dart`) dùng `range(từ, đến)` lặp tới khi trang trả về ít hơn 1000 dòng, nên không mất lịch khi người dùng có nhiều dòng.
11. **Sao dùng Edge Function cho AI?** Khóa Gemini là bí mật, để trong app thì bị giải nén ra được. Edge Function chạy trên máy chủ, cất khóa trong Secrets, kiểm tra người gọi đã đăng nhập rồi mới hỏi Gemini; app chỉ gọi hàm.
12. **App có dùng được khi mất mạng không?** Không có chế độ offline: mọi dữ liệu nằm trên Supabase, mất mạng thì app báo lỗi tiếng Việt kèm nút Thử lại và không làm mất nội dung đang nhập. Riêng các nhắc lịch đã đặt vào hệ điều hành thì vẫn kêu vì là thông báo cục bộ.

### 4.6. Bài tập, điểm danh, thống kê (đợt 6)

```mermaid
erDiagram
  AUTH_USERS ||--o{ TASKS : "cascade"
  AUTH_USERS ||--o{ ATTENDANCE : "cascade"
  SCHEDULES ||--o| ATTENDANCE : "attendance.schedule_id -> schedules.id, unique, cascade"
  TASKS {
    uuid id PK
    uuid user_id FK "default auth.uid()"
    text title "1 đến 200 ký tự"
    text subject "tối đa 120"
    text note "tối đa 1000"
    timestamptz due_at "hạn nộp"
    int remind_minutes "null, 0, 5, 15, 30, 60, 1440"
    timestamptz done_at "null là chưa xong"
    timestamptz created_at
  }
  ATTENDANCE {
    uuid id PK
    uuid user_id FK "default auth.uid()"
    uuid schedule_id FK "unique: mỗi buổi một dòng"
    text status "present, absent, late"
    text note
    timestamptz marked_at
  }
```

Cả hai bảng bật RLS "chỉ dòng của mình". Riêng `attendance` còn kiểm tra thêm: `schedule_id` phải là buổi học của chính người đó.

- `weekly_stats(week_start date)`: các dòng `(kind, sessions, minutes)` của 7 ngày từ `week_start`, tính theo giờ Việt Nam.
- `attendance_summary()`: mỗi môn (gom theo tên) một dòng `(title, total, present, late, absent, unmarked, absent_rate)` cho các buổi học đã qua.

Cả hai hàm là **`security invoker`**: chạy bằng quyền của người gọi, nên RLS vẫn áp dụng và mỗi người chỉ tính trên dữ liệu của mình. Khác với `handle_new_user` là `security definer` (chạy bằng quyền chủ database, bỏ qua RLS); nếu hai hàm thống kê mà `definer` thì người này sẽ đếm được lịch của người khác.

### 4.7. 4 câu thầy có thể hỏi thêm

1. **Khóa ngoại và `on delete cascade` là gì?** `attendance.schedule_id` là khóa ngoại trỏ tới `schedules.id`: database không cho điểm danh một buổi không tồn tại. `on delete cascade` nghĩa là xóa buổi học thì dòng điểm danh của nó bị xóa theo, app không phải xóa tay.
2. **`unique` trên `attendance.schedule_id` để làm gì?** Mỗi buổi chỉ có một trạng thái. Nhờ đó app dùng `upsert(..., onConflict: 'schedule_id')`: chưa có thì thêm, có rồi thì đổi trạng thái; bấm hai lần không sinh hai dòng.
3. **`rpc` là gì?** `client.rpc('weekly_stats', params: {...})` gọi một hàm SQL đã viết sẵn trong database và nhận về các dòng, giống gọi một hàm từ xa.
4. **Vì sao tính thống kê trong database thay vì trong app?** Database gom và cộng ngay trên dữ liệu, chỉ gửi về vài dòng kết quả, không phải tải cả nghìn lịch xuống để đếm; cách tính cũng nằm một chỗ. Bản DEMO không có database nên `MemoryStore` tính bằng Dart theo đúng luật đó (`statsOfWeek`, `summarizeAttendance`), và có test.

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
    +loadTasks() Future
    +markAttendance() Future
    +weeklyStats(DateTime) Future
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

## 6. Cây thư mục: mỗi chức năng một thư mục

Đọc từ trên xuống: phần dùng chung và kho dữ liệu trước, rồi từng chức năng. Trong mỗi chức năng: `models/` là lớp dữ liệu, `data/` là lệnh đọc/ghi database của đúng bảng đó (kèm câu SQL tương đương), `screens/` là giao diện, file nằm ngay trong thư mục là logic thuần.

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

`MemoryStore` và `SupabaseStore` không còn chứa lệnh nào: chúng chỉ ghép các `mixin` trong `data/` của từng chức năng (`class SupabaseStore with SchedulesData, TasksData, ... implements AppStore`). Muốn biết app ghi gì vào bảng nào thì mở file `*_data.dart` của chức năng đó.

### 6.1. Từng chức năng dùng gì

| Chức năng | Bảng / hàm database | File chính | Lesson |
|---|---|---|---|
| Tài khoản | Auth, bảng `profiles` | `login_screen.dart`, `recovery_link.dart`, `profile_data.dart` | 3, 4, 5, 6 |
| Lịch | bảng `schedules` | `calendar_screen.dart`, `schedule_item.dart`, `schedules_data.dart`, `reminders.dart` | 2, 3, 4, 5 |
| Nhờ Yui | Edge Function `ai-schedule` (không ghi database) | `assistant.dart`, `assistant_screen.dart`, `image_pick.dart` | 2 (enum), 3, 5, 8 (`image_picker`, `file_selector`) |
| Bài tập | bảng `tasks` | `task_item.dart`, `tasks_screen.dart`, `task_form.dart`, `tasks_data.dart` | 2, 3, 4, 5, 6 (vuốt) |
| Điểm danh | bảng `attendance`, hàm `attendance_summary()` | `attendance.dart`, `attendance_buttons.dart`, `attendance_screen.dart` | 2 (enum), 3, 4, 5 |
| Thống kê | hàm `weekly_stats()` | `week_stats.dart`, `stats_screen.dart`, `stats_data.dart` | 2, 3, 4, 5 |
| Công việc | bảng `cases`, `case_messages` | `work_screen.dart`, `case_detail_screen.dart`, `eta.dart` | 2, 3, 4, 5 |
| Cài đặt | bảng `user_settings` | `settings_screen.dart`, `backup.dart` | 4, 5, 6, 9 |

## 7. Tính năng → Lesson → file

Bảng theo chức năng ở mục 6.1; bảng dưới đây theo từng kỹ thuật.

Nội dung từng Lesson theo `CLAUDE.md` và `SKILLS.md`: 2 là class/enum/List/switch, 3 là abstract/kế thừa/mixin/async, 4 là các widget cơ bản, 5 là Stateless/Stateful/setState/Navigator, 6 là assets và chạm, 8 là thư viện pub.dev, 9 là JSON và REST. **Lesson 1 và 7 chưa có mô tả trong hai file đó**, nên ở Lesson 1 chỉ ghi phần khởi tạo project (cần Chiến kiểm lại), Lesson 7 chưa gắn tính năng nào.

| Tính năng | Lesson | File |
|---|---|---|
| Tạo project, `runApp`, `MaterialApp`, theme | 1 | `lib/main.dart`, `pubspec.yaml` |
| enum loại lịch, `List`, `switch` đổi loại → nhãn/biểu tượng | 2 | `schedule_item.dart`, `lib/chung/ui.dart` |
| Điền nhanh theo tiết (`const periodTimes`) | 2 | `lib/chuc_nang/b_lich/models/schedule_item.dart` |
| Ca qua đêm, lặp tuần, kiểm tra trùng giờ | 2, 3 | `schedule_item.dart` (`computeEnd`, `weeklySeries`, `conflictsOf`) |
| Chuỗi lặp `seriesId`, xóa "chỉ lịch này / từ đây / cả chuỗi" | 2, 3 | `schedule_item.dart`, `schedule_form.dart`, `app_store.dart` |
| Tìm kiếm bỏ dấu tiếng Việt (`foldText`) | 2 | `lib/chuc_nang/b_lich/screens/search_screen.dart` |
| Đọc ETA từ tin nhắn (regex) | 2, 3 | `lib/chuc_nang/g_cong_viec/eta.dart` |
| Câu Yui nói: hàm thuần `yuiSays` | 2, 3 | `lib/chuc_nang/b_lich/yui_says.dart` |
| Chọn nhanh: hàm thuần `QuickPick`, tính ngày T2…CN, ghép câu | 2, 3 | `lib/chuc_nang/c_nho_yui/quick_pick.dart` |
| 4 loại lịch kế thừa `ScheduleItem` (abstract), mixin `Remindable` | 3 | `lib/chuc_nang/b_lich/models/schedule_item.dart` |
| Kho dữ liệu: `abstract AppStore` + `MemoryStore` + `SupabaseStore` | 3 | `lib/du_lieu/` |
| `async/await`, `Future`, kiểm tra `mounted`, lỗi tiếng Việt | 3 | `supabase_store.dart`, mọi màn hình |
| Trợ lý AI: `abstract Assistant`, `SupabaseAssistant`, `DemoAssistant` | 3 | `lib/chuc_nang/c_nho_yui/assistant.dart` |
| Thông báo nhắc lịch (app đóng vẫn báo) | 3 | `lib/chuc_nang/b_lich/reminders.dart`, `android/app/src/main/AndroidManifest.xml` |
| Đăng nhập, đăng ký, quên mật khẩu (Supabase Auth) | 3, 5 | `lib/chuc_nang/a_tai_khoan/screens/` |
| Container, Row, Column, Stack, Text, Image, Button, Icon | 4 | `calendar_screen.dart`, `work_screen.dart`, `home_screen.dart` |
| Thanh chọn nhanh: `Wrap`, nút ≥ 40, `showDatePicker`, `showTimePicker` | 4, 5 | `lib/chuc_nang/c_nho_yui/screens/quick_pick_bar.dart` |
| `StatelessWidget` / `StatefulWidget`, `setState`, `initState`/`dispose` | 5 | mọi màn hình trong `screens/` của từng chức năng |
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
| Hoạt hình Lottie từ file JSON trong assets | 8 | `lib/chung/yui_lottie.dart`, `assets/lottie/` |
| Model `Holiday` bằng `json_serializable` + `build_runner` | 9 | `lib/chuc_nang/b_lich/models/holiday.dart`, `holiday.g.dart` |
| `jsonEncode` / `jsonDecode`: sao lưu và khôi phục lịch | 9 | `lib/chuc_nang/h_cai_dat/backup.dart`, `settings_screen.dart` |
| Ngày lễ trên lịch, Yui nói "Mai là … nè!" và khi xem ngày lễ | 2, 9 | `calendar_screen.dart`, `yui_says.dart` |

Ngoài lesson (đã ghi ở đầu file tương ứng): `CustomPaint` vẽ mắt Yui (`yui_face.dart`), `AnimatedSwitcher` đổi ngày (`calendar_screen.dart`).
