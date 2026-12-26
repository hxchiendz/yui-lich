# Skill và plugin dùng cho project

| Tên | Dùng khi nào |
|---|---|
| Superpowers | Lập kế hoạch trước khi viết code, chia việc, tự kiểm tra trước khi báo xong |
| Karpathy guidelines | Chỉ sửa đúng chỗ cần sửa |
| Ponytail | Giữ code đơn giản, bỏ lớp trừu tượng thừa |
| Context7 | Tra tài liệu đúng phiên bản của supabase_flutter, flutter_local_notifications |
| Playwright | Chỉ khi chạy bản web. App này là Android nên chụp màn hình bằng adb |
| UI UX Pro Max, design-system, ui-styling, design | Chỉnh màu, khoảng cách, cỡ chữ. Giữ phong cách Yui |
| brand, banner-design, slides | Khi làm slide hoặc poster thuyết trình, không cần lúc viết app |

Không dùng csharp-lsp và Microsoft Learn vì project này không phải C#/.NET.

Xem plugin đã cài: gõ `/plugin` trong Claude Code.
Thêm Context7 nếu thiếu: `claude mcp add context7 -- npx -y @upstash/context7-mcp`

## Thư viện pub.dev (đợt 3, Lesson 8–9)
| Gói | Dùng làm gì |
|---|---|
| lottie | Hoạt hình Yui đang nghĩ, màn trống |
| dio | Gọi API ngày lễ (REST GET) |
| url_launcher | Mở link trong màn Liên kết |
| json_annotation + json_serializable + build_runner | Sinh fromJson/toJson cho model Holiday |
