// Tab Cài đặt: hồ sơ, sáng/tối/hệ thống, 4 màu chủ đạo, 2 ảnh nền, sao lưu/khôi phục JSON, đăng xuất. Lưu vào user_settings.
// Kiến thức: Lesson 9 (jsonEncode/jsonDecode qua backup.dart), Lesson 4 (Wrap, Container, Image), Lesson 5 (StatefulWidget, setState, callback), Lesson 6 (asset, chạm).
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../../a_tai_khoan/models/profile.dart';
import '../../b_lich/models/schedule_item.dart';
import '../../e_diem_danh/screens/attendance_screen.dart';
import '../../f_thong_ke/screens/stats_screen.dart';
import '../backup.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store, required this.settings, required this.onSettings, required this.items, required this.onChanged, this.email, this.onSignOut, this.profile = const Profile(), this.onProfile});

  final AppStore store;
  final List<ScheduleItem> items; // để sao lưu
  final VoidCallback onChanged; // tải lại dữ liệu sau khi khôi phục
  final String? email; // null khi chạy DEMO
  final Profile profile;
  final ValueChanged<Profile>? onProfile; // báo màn cha để cập nhật lời chào
  final UserSettings settings;
  final ValueChanged<UserSettings> onSettings;
  final Future<void> Function()? onSignOut; // null khi chạy DEMO

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool saving = false;

  /// Áp dụng ngay cho đẹp, rồi lưu lên máy chủ. Lỗi thì báo kèm Thử lại.
  Future<void> change(UserSettings next) async {
    widget.onSettings(next);
    setState(() => saving = true);
    try {
      await widget.store.saveSettings(next);
    } catch (e) {
      if (mounted) showRetrySnack(context, describeError(e), () => change(next));
    }
    if (mounted) setState(() => saving = false);
  }

  /// Hộp thoại sửa họ tên và MSSV. Lưu lỗi thì giữ hộp thoại, giữ nội dung và báo kèm nút Thử lại.
  Future<void> editProfile() async {
    var name = widget.profile.fullName, sid = widget.profile.studentId; // không dùng controller: dispose khi hộp thoại còn đang đóng sẽ báo lỗi
    var saving = false;
    String error = '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Sửa hồ sơ'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(key: const Key('profileName'), initialValue: name, onChanged: (v) => name = v, decoration: const InputDecoration(labelText: 'Họ tên', border: OutlineInputBorder())),
              const SizedBox(height: Space.md),
              TextFormField(key: const Key('profileId'), initialValue: sid, onChanged: (v) => sid = v, decoration: const InputDecoration(labelText: 'MSSV', border: OutlineInputBorder())),
              if (saving) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
              if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error, style: TextStyle(color: Theme.of(ctx).colorScheme.error))),
            ]),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Hủy')),
            FilledButton(
              key: const Key('profileSave'),
              onPressed: saving
                  ? null
                  : () async {
                      if (name.trim().isEmpty) return setD(() => error = 'Hãy nhập họ tên.');
                      final next = Profile(fullName: name.trim(), studentId: sid.trim());
                      setD(() {
                        saving = true;
                        error = '';
                      });
                      try {
                        await widget.store.saveProfile(next);
                        widget.onProfile?.call(next);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        if (ctx.mounted) {
                          setD(() {
                            saving = false;
                            error = '${describeError(e)} Bấm Thử lại.';
                          });
                        }
                      }
                    },
              child: Text(error.isEmpty ? 'Lưu' : 'Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  /// Hộp thoại hiện chuỗi JSON sao lưu, có nút Sao chép.
  Future<void> backup() async {
    final text = backupJson(widget.items);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Sao lưu ${widget.items.length} lịch'),
        content: SingleChildScrollView(child: SelectableText(text, style: const TextStyle(fontSize: 12))),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (ctx.mounted) showInfoSnack(ctx, 'Đã sao chép');
            },
            child: const Text('Sao chép'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
        ],
      ),
    );
  }

  /// Dán JSON → kiểm tra từng dòng → hỏi lại → lưu một lần. Không xóa hay ghi đè lịch đang có.
  Future<void> restore() async {
    var typed = ''; // không dùng TextEditingController: dispose ngay sau hộp thoại làm TextField còn đang đóng báo lỗi
    final pasted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Khôi phục từ JSON'),
        content: TextField(key: const Key('restoreInput'), onChanged: (v) => typed = v, minLines: 3, maxLines: 8, decoration: const InputDecoration(hintText: 'Dán chuỗi đã sao lưu vào đây', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(ctx, typed), child: const Text('Kiểm tra')),
        ],
      ),
    );
    if (pasted == null || !mounted) return;
    final RestoreResult result;
    try {
      result = restoreFromJson(pasted);
    } on FormatException catch (e) {
      showInfoSnack(context, e.message);
      return;
    }
    if (result.items.isEmpty) {
      showInfoSnack(context, 'Thêm được 0 lịch, bỏ ${result.bad} dòng sai.');
      return;
    }
    final ok = await confirm(context, 'Khôi phục lịch', 'Thêm được ${result.items.length} lịch, bỏ ${result.bad} dòng sai. Lịch đang có được giữ nguyên. Thêm các lịch này?', yes: 'Thêm');
    if (!ok || !mounted) return;
    setState(() => saving = true);
    try {
      await widget.store.addSchedules(result.items);
      widget.onChanged();
      if (mounted) showInfoSnack(context, 'Đã thêm ${result.items.length} lịch.');
    } catch (e) {
      if (mounted) showRetrySnack(context, describeError(e), restore);
    }
    if (mounted) setState(() => saving = false);
  }

  Widget backgroundTile(String key) {
    final scheme = Theme.of(context).colorScheme;
    final selected = widget.settings.background == key;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Ảnh nền ${backgrounds[key]}',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => change(widget.settings.copyWith(background: key)),
        child: Container(
          width: 96,
          height: 64,
          alignment: Alignment.center,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 3 : 1),
          ),
          child: key == 'none'
              ? Text('Trơn', style: TextStyle(color: scheme.onSurface))
              : Stack(fit: StackFit.expand, children: [
                  Image.asset('assets/$key.jpg', fit: BoxFit.cover),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      color: Colors.black54,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(backgrounds[key]!, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                  ),
                ]),
        ),
      ),
    );
  }

  /// Nhóm cài đặt: tiêu đề nhỏ phía trên, nội dung nằm trong một thẻ.
  Widget group(String title, List<Widget> children) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.sm), child: Text(title, style: TextStyle(fontSize: Sizes.caption, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant))),
      Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: Space.xs), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))),
    ]);
  }

  /// Một dòng: icon bên trái, mũi tên bên phải (khi chạm được).
  Widget row(IconData icon, String title, String subtitle, VoidCallback? onTap) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  /// Hỏi lại trước khi đăng xuất.
  Future<void> askSignOut() async {
    final ok = await confirm(context, 'Đăng xuất', 'Đăng xuất khỏi tài khoản này? Lịch đã lưu vẫn còn trên máy chủ, nhắc đã đặt sẽ bị hủy.', yes: 'Đăng xuất');
    if (ok && mounted) await widget.onSignOut?.call();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = widget.settings;
    final sectionPad = const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.md);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(backgroundColor: Colors.transparent, title: const Text('Cài đặt')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
        children: [
          if (saving) const LinearProgressIndicator(),
          group('Hồ sơ', [
            ListTile(
              leading: const Icon(Icons.account_circle, size: 40),
              title: Text(widget.profile.fullName.isEmpty ? 'Chưa có họ tên' : widget.profile.fullName, key: const Key('profileTitle')),
              subtitle: Text(['MSSV: ${widget.profile.studentId.isEmpty ? 'chưa có' : widget.profile.studentId}', if (widget.email != null) widget.email!].join('\n')),
              isThreeLine: widget.email != null,
              trailing: IconButton(key: const Key('editProfile'), tooltip: 'Sửa hồ sơ', onPressed: editProfile, icon: const Icon(Icons.edit)),
            ),
          ]),
          group('Giao diện', [
            Padding(
              padding: sectionPad,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'system', label: Text('Hệ thống', maxLines: 1), icon: Icon(Icons.brightness_auto)),
                  ButtonSegment(value: 'light', label: Text('Sáng', maxLines: 1), icon: Icon(Icons.light_mode)),
                  ButtonSegment(value: 'dark', label: Text('Tối', maxLines: 1), icon: Icon(Icons.dark_mode)),
                ],
                selected: {s.theme},
                showSelectedIcon: false,
                style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 48))),
                onSelectionChanged: (v) => change(s.copyWith(theme: v.first)),
              ),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, Space.sm), child: Text('Màu chủ đạo', style: Theme.of(context).textTheme.titleMedium)),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
              child: Wrap(spacing: Space.md, runSpacing: Space.md, children: [
                for (final e in themeColors.entries)
                  Semantics(
                    button: true,
                    selected: s.color == e.value,
                    label: 'Màu ${e.key}',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => change(s.copyWith(color: e.value)),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(color: Color(e.value), shape: BoxShape.circle, border: Border.all(color: s.color == e.value ? scheme.onSurface : Colors.transparent, width: 3)),
                        child: s.color == e.value ? const Icon(Icons.check, color: Colors.white) : null,
                      ),
                    ),
                  ),
              ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, Space.sm), child: Text('Ảnh nền', style: Theme.of(context).textTheme.titleMedium)),
            Padding(padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md), child: Wrap(spacing: Space.md, runSpacing: Space.md, children: [for (final k in backgrounds.keys) backgroundTile(k)])),
          ]),
          group('Học tập', [
            row(Icons.bar_chart, 'Thống kê tuần', 'Giờ học, giờ làm theo tuần', () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StatsScreen(store: widget.store)))),
            row(Icons.how_to_reg, 'Chuyên cần', 'Số buổi vắng theo môn', () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AttendanceScreen(store: widget.store)))),
          ]),
          group('Dữ liệu', [
            row(Icons.upload_file, 'Sao lưu lịch', 'Tạo chuỗi JSON để sao chép', backup),
            row(Icons.download, 'Khôi phục từ JSON', 'Dán chuỗi đã sao lưu, chỉ thêm lịch', saving ? null : restore),
          ]),
          if (widget.onSignOut != null)
            group('Tài khoản', [
              Padding(
                padding: sectionPad,
                child: FilledButton.icon(
                  key: const Key('signOut'),
                  style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
                  onPressed: askSignOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('Đăng xuất'),
                ),
              ),
            ]),
        ],
      ),
    );
  }
}
