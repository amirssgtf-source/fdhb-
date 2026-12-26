import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

void main() => runApp(const BinaryMediaApp());

class BinaryMediaApp extends StatelessWidget {
  const BinaryMediaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Binary Media Converter',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F8C)),
          useMaterial3: true,
        ),
        home: const ConverterPage(),
      );
}

class ConverterPage extends StatefulWidget {
  const ConverterPage({super.key});
  @override
  State<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends State<ConverterPage> {
  static const int maxInputBytes = 8 * 1024 * 1024;
  bool busy = false;
  String status = 'یک عکس یا ویدیوی کوچک انتخاب کن.';
  String? lastFileName;

  static const mediaExtensions = <String>[
    'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp',
    'mp4', 'mov', 'mkv', 'avi', 'webm', 'm4v',
  ];

  Future<void> encodeMedia() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: mediaExtensions,
      withData: true,
    );
    if (selection == null) return;
    final file = selection.files.single;
    final data = file.bytes;
    if (data == null) {
      showMessage('نتوانستم محتوای فایل را بخوانم.');
      return;
    }
    if (data.length > maxInputBytes) {
      showMessage('نسخه فعلی برای فایل‌های حداکثر ۸ مگابایت بهینه شده است. فایل کوچک‌تری انتخاب کن.');
      return;
    }

    setState(() {
      busy = true;
      lastFileName = file.name;
      status = 'در حال تبدیل ' + file.name + ' به بیت‌های صفر و یک…';
    });
    try {
      final encoded = BinaryMediaCodec.encode(data, file.name);
      final output = await FilePicker.platform.saveFile(
        dialogTitle: 'ذخیره فایل صفر و یک',
        fileName: file.name + '.bits',
        type: FileType.custom,
        allowedExtensions: const ['bits'],
        bytes: Uint8List.fromList(utf8.encode(encoded)),
      );
      if (!mounted) return;
      setState(() {
        status = output == null
            ? 'ذخیره لغو شد؛ فایل اصلی بدون تغییر باقی ماند.'
            : 'تبدیل با موفقیت انجام شد.\nفایل .bits آماده انتقال به دستگاه دیگر است.';
      });
    } catch (error) {
      showMessage('خطا هنگام تبدیل: ' + error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> restoreMedia() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['bits', 'txt'],
      withData: true,
    );
    if (selection == null) return;
    final file = selection.files.single;
    final data = file.bytes;
    if (data == null) {
      showMessage('نتوانستم فایل ورودی را بخوانم.');
      return;
    }

    setState(() {
      busy = true;
      status = 'در حال بازسازی فایل از صفر و یک…';
    });
    try {
      final restored = BinaryMediaCodec.decode(utf8.decode(data));
      final output = await FilePicker.platform.saveFile(
        dialogTitle: 'ذخیره فایل بازسازی‌شده',
        fileName: restored.fileName,
        bytes: restored.bytes,
      );
      if (!mounted) return;
      setState(() {
        status = output == null
            ? 'ذخیره لغو شد.'
            : 'بازسازی کامل شد.\nنام: ' + restored.fileName +
                '\nحجم: ' + restored.bytes.length.toString() + ' بایت';
      });
    } catch (error) {
      showMessage('فایل صفر و یک معتبر نیست یا ناقص است: ' + error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    setState(() => status = message);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('تبدیل‌کننده دودویی رسانه'),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.data_object, size: 78, color: Color(0xFF087F8C)),
                    const SizedBox(height: 12),
                    const Text(
                      'عکس و فیلم ↔ ۰ و ۱',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'فایل رسانه را به متن بیت‌های واقعی تبدیل کن؛ سپس فایل .bits را به دستگاه دیگر ببر و نسخه اصلی را بازسازی کن.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 26),
                    FilledButton.icon(
                      onPressed: busy ? null : encodeMedia,
                      icon: const Icon(Icons.code),
                      label: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('تبدیل عکس یا فیلم به ۰ و ۱'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: busy ? null : restoreMedia,
                      icon: const Icon(Icons.restore),
                      label: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('بازسازی فایل از ۰ و ۱'),
                      ),
                    ),
                    if (busy) ...[
                      const SizedBox(height: 22),
                      const Center(child: CircularProgressIndicator()),
                    ],
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('وضعیت', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text(status, textDirection: TextDirection.rtl),
                            if (lastFileName != null) ...[
                              const SizedBox(height: 8),
                              Text('آخرین فایل: ' + lastFileName!,
                                  style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'نکته: خروجی متنی صفر و یک حدود ۸ برابر فایل اصلی فضا می‌گیرد. در این نسخه اندازه ورودی به ۸ مگابایت محدود شده است.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class RestoredMedia {
  const RestoredMedia(this.fileName, this.bytes);
  final String fileName;
  final Uint8List bytes;
}

class BinaryMediaCodec {
  static String encode(Uint8List bytes, String fileName) {
    final name = base64Url.encode(utf8.encode(fileName));
    final bits = StringBuffer();
    for (final byte in bytes) {
      bits.write(byte.toRadixString(2).padLeft(8, '0'));
    }
    return 'BMC01\nname:' + name + '\nsize:' + bytes.length.toString() +
        '\n\n' + bits.toString();
  }

  static RestoredMedia decode(String input) {
    if (!input.startsWith('BMC01\n')) {
      throw const FormatException('شناسه فایل BMC01 پیدا نشد');
    }
    final separator = input.indexOf('\n\n');
    if (separator < 0) throw const FormatException('سربرگ ناقص است');
    final header = input.substring(0, separator).split('\n');
    if (header.length != 3 ||
        !header[1].startsWith('name:') ||
        !header[2].startsWith('size:')) {
      throw const FormatException('اطلاعات فایل ناقص است');
    }

    final fileName = utf8.decode(base64Url.decode(header[1].substring(5)));
    final expectedSize = int.parse(header[2].substring(5));
    final bits = input.substring(separator + 2).replaceAll(RegExp(r'\s+'), '');
    if (bits.length != expectedSize * 8) {
      throw const FormatException('تعداد بیت‌ها با اندازه ثبت‌شده مطابقت ندارد');
    }
    if (!RegExp(r'^[01]*$').hasMatch(bits)) {
      throw const FormatException('داده فقط باید شامل صفر و یک باشد');
    }

    final output = Uint8List(expectedSize);
    for (var i = 0; i < expectedSize; i++) {
      output[i] = int.parse(bits.substring(i * 8, i * 8 + 8), radix: 2);
    }
    return RestoredMedia(fileName, output);
  }
}
