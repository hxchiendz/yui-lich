// Màn "Liên kết & thông tin": danh sách link (sao chép / mở) và khung thông tin app. Không hiện khóa hay mật khẩu.
// Kiến thức: Lesson 8 (url_launcher, Clipboard), Lesson 4 (Column, Card, Row), Lesson 3 (async/await, mounted).
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../links.dart';
import '../chung/ui.dart';

const appVersion = '1.0.0'; // viết tay, khớp `version` trong pubspec.yaml

class LinksScreen extends StatelessWidget {
  const LinksScreen({super.key, this.email});

  final String? email; // null khi chạy DEMO

  Future<void> copy(BuildContext context, AppLink link) async {
    await Clipboard.setData(ClipboardData(text: link.url));
    if (context.mounted) showInfoSnack(context, 'Đã sao chép');
  }

  Future<void> open(BuildContext context, AppLink link) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication);
    } catch (_) {} // không có trình duyệt, hoặc link hỏng: báo ở dưới, không crash
    if (!ok && context.mounted) showInfoSnack(context, 'Không mở được liên kết này. Hãy thử Sao chép rồi dán vào trình duyệt.');
  }

  Widget linkCard(BuildContext context, AppLink link) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(link.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(link.description, style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(link.url, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          Wrap(spacing: 8, children: [
            TextButton.icon(onPressed: () => copy(context, link), icon: const Icon(Icons.copy, size: 18), label: const Text('Sao chép')),
            TextButton.icon(onPressed: () => open(context, link), icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Mở')),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Liên kết & thông tin')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text('Thông tin', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Phiên bản app: $appVersion'),
                Text('Chế độ: ${email == null ? 'DEMO (dữ liệu mẫu)' : 'Supabase'}'),
                Text('Đang đăng nhập: ${email ?? 'không (chế độ DEMO)'}', style: TextStyle(color: scheme.onSurfaceVariant)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Text('Liên kết', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final link in appLinks) linkCard(context, link),
        ],
      ),
    );
  }
}
