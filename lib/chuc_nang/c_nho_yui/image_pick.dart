// Lấy ảnh gửi cho Yui: từ file (kéo thả vào máy ảo), thư viện hoặc camera. File được kiểm tra và thu nhỏ trước khi gửi.
// Kiến thức: Lesson 8 (file_selector, image_picker từ pub.dev), Lesson 2 (enum, switch), Lesson 3 (async/await, Future).
import 'dart:math' show max;
import 'dart:typed_data' show Uint8List;
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';

import 'assistant.dart';

enum ImageFrom { file, gallery, camera }

const _maxFileBytes = 10 * 1024 * 1024;
const _maxSide = 1600;

/// Trả về null nếu người dùng bấm quay lại mà không chọn.
Future<ChatImage?> pickWithPlugin(ImageFrom from) async {
  switch (from) {
    case ImageFrom.file:
      final file = await openFile(acceptedTypeGroups: const [
        XTypeGroup(label: 'Ảnh', extensions: ['jpg', 'jpeg', 'png', 'webp'], mimeTypes: ['image/jpeg', 'image/png', 'image/webp']),
      ]);
      return file == null ? null : imageFromFile(file);
    case ImageFrom.gallery || ImageFrom.camera:
      final source = from == ImageFrom.camera ? ImageSource.camera : ImageSource.gallery;
      final file = await ImagePicker().pickImage(source: source, imageQuality: 70, maxWidth: 1600, maxHeight: 1600);
      return file == null ? null : ChatImage(await file.readAsBytes());
  }
}

/// Kiểm tra file đã chọn. Sai loại hoặc quá lớn thì ném [AssistantException] có câu tiếng Việt.
Future<ChatImage> imageFromFile(XFile file) async {
  if (await file.length() > _maxFileBytes) throw const AssistantException('Ảnh lớn hơn 10 MB. Bạn chọn ảnh nhỏ hơn nhé.');
  final bytes = await file.readAsBytes();
  if (!_isPhoto(bytes)) throw const AssistantException('File này không phải ảnh JPG, PNG hay WEBP.');
  return shrink(bytes);
}

/// Xem vài byte đầu, không tin vào đuôi file.
bool _isPhoto(Uint8List b) =>
    b.length > 12 &&
    ((b[0] == 0xff && b[1] == 0xd8) || (b[0] == 0x89 && b[1] == 0x50) || String.fromCharCodes(b.sublist(8, 12)) == 'WEBP');

/// Ảnh đã đủ nhỏ thì giữ nguyên. Lớn hơn thì thu cạnh dài còn 1600; dart:ui chỉ ghi được PNG,
/// nên nếu PNG vẫn quá nặng thì thu tiếp còn 1000.
Future<ChatImage> shrink(Uint8List bytes) async {
  final info = await ui.ImageDescriptor.encoded(await ui.ImmutableBuffer.fromUint8List(bytes));
  final long = max(info.width, info.height);
  if (long <= _maxSide && bytes.length <= ChatImage.maxBytes) return ChatImage(bytes);
  var out = bytes;
  for (final side in [_maxSide, 1000]) {
    final wide = info.width >= info.height;
    final target = long < side ? long : side;
    final codec = await info.instantiateCodec(targetWidth: wide ? target : null, targetHeight: wide ? null : target);
    final frame = await codec.getNextFrame();
    out = (await frame.image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    frame.image.dispose();
    codec.dispose();
    if (out.length <= ChatImage.maxBytes) break;
  }
  info.dispose();
  return ChatImage(out);
}
