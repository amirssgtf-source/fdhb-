import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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
  bool busy = false;
  String status = 'یک عکس یا ویدیو انتخاب کن.';
  String? lastFileName;

  static const mediaExtensions = <String>[
    'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp',
    'mp4', 'mov', 'mkv', 'avi', 'webm', 'm4v',
  ];

  Stream<List<int>> _fileStream(PlatformFile file) {
    if (file.readStream != null) return file.readStream!;
    if (file.path != null) return File(file.path!).openRead();
    throw StateError('این فایل قابل خواندن نیست.');
  }

  Future<File> _newTempFile(String suffix) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return File(dir.path + '/binary_media_' + stamp.toString() + '.' + suffix);
  }

  Future<void> _exportFile(File file, String suggestedName) async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final destination = await FilePicker.platform.saveFile(
        dialogTitle: 'ذخیره فایل خروجی',
        fileName: suggestedName,
      );
      if (destination == null) throw StateError('ذخیره لغو شد.');
      await file.copy(destination);
    } else {
      await Share.shareXFiles(
        [XFile(file.path, name: suggestedName)],
        text: 'فایل خروجی Binary Media Converter',
      );
    }
  }

  Future<void> encodeMedia() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: mediaExtensions,
      withReadStream: true,
    );
    if (selection == null) return;
    final input = selection.files.single;
    setState(() {
      busy = true;
      lastFileName = input.name;
      status = 'در حال تبدیل پیوسته ' + input.name + ' به صفر و یک…';
    });

    File? output;
    try {
      output = await _newTempFile('bits');
      final size = await BinaryMediaCodec.encodeStream(
        _fileStream(input), output, input.name, input.size,
      );
      await _exportFile(output, input.name + '.bits');
      if (!mounted) return;
      setState(() {
        status = 'تبدیل تمام شد.\nحجم اصلی: ' + size.toString() +
            ' بایت\nفایل .bits آماده انتقال است.';
      });
    } catch (error) {
      if (mounted) showMessage('خطا هنگام تبدیل: ' + error.toString());
    } finally {
      if (output != null &&
          await output.exists() &&
          (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
        try { await output.delete(); } catch (_) {}
      }
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> restoreMedia() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['bits', 'txt'],
      withReadStream: true,
    );
    if (selection == null) return;
    final input = selection.files.single;
    setState(() {
      busy = true;
      status = 'در حال بازسازی پیوسته فایل از بیت‌ها…';
    });

    File? output;
    try {
      output = await _newTempFile('restored');
      final result = await BinaryMediaCodec.decodeStream(_fileStream(input), output);
      await _exportFile(output, result.fileName);
      if (!mounted) return;
      setState(() {
        status = 'بازسازی کامل شد.\nنام فایل: ' + result.fileName +
            '\nحجم: ' + result.byteCount.toString() + ' بایت';
      });
    } catch (error) {
      if (mounted) showMessage('فایل صفر و یک معتبر نیست یا ناقص است: ' + error.toString());
    } finally {
      if (output != null && await output.exists()) {
        try { await output.delete(); } catch (_) {}
      }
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
                      'فایل را به متن واقعی بیت‌ها تبدیل کن و در دستگاه دیگر دوباره بساز. پردازش به‌صورت تکه‌ای انجام می‌شود.',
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
                      'نسخه جدید پردازش را به‌صورت جریانی انجام می‌دهد و محدودیت ۸ مگابایت ندارد. خروجی متنی تقریباً ۸ برابر فایل اصلی فضا می‌گیرد.',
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

class DecodedFileInfo {
  const DecodedFileInfo(this.fileName, this.byteCount);
  final String fileName;
  final int byteCount;
}

class BinaryMediaCodec {
  static Future<int> encodeStream(
    Stream<List<int>> input,
    File output,
    String fileName,
    int expectedSize,
  ) async {
    final safeName = base64Url.encode(utf8.encode(fileName));
    final sink = output.openWrite();
    var total = 0;
    try {
      sink.write('BMC02\nname:' + safeName + '\nsize:' +
          expectedSize.toString() + '\n\n');
      final text = StringBuffer();
      await for (final chunk in input) {
        for (final byte in chunk) {
          text.write(byte.toRadixString(2).padLeft(8, '0'));
          total++;
        }
        if (text.length >= 65536) {
          sink.write(text.toString());
          text.clear();
        }
      }
      if (text.isNotEmpty) sink.write(text.toString());
      if (total != expectedSize) {
        throw StateError('اندازه فایل هنگام خواندن تغییر کرده است.');
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    return total;
  }

  static Future<DecodedFileInfo> decodeStream(
    Stream<List<int>> input,
    File output,
  ) async {
    final sink = output.openWrite();
    final lines = <String>[];
    final line = StringBuffer();
    var inBody = false;
    var expectedBytes = -1;
    var currentByte = 0;
    var bitsInByte = 0;
    var written = 0;
    final pending = BytesBuilder(copy: false);

    void flushBytes() {
      if (pending.length > 0) sink.add(pending.takeBytes());
    }

    try {
      await for (final textChunk in utf8.decoder.bind(input)) {
        for (final code in textChunk.codeUnits) {
          if (!inBody) {
            if (code == 10) {
              lines.add(line.toString().replaceAll('\r', ''));
              line.clear();
              if (lines.length == 4 && lines[3].isEmpty) {
                if (lines[0] != 'BMC02' ||
                    !lines[1].startsWith('name:') ||
                    !lines[2].startsWith('size:')) {
                  throw const FormatException('سربرگ BMC02 معتبر نیست');
                }
                expectedBytes = int.parse(lines[2].substring(5));
                inBody = true;
                continue;
              }
              if (lines.length > 4) {
                throw const FormatException('سربرگ فایل نامعتبر است');
              }
            } else {
              line.writeCharCode(code);
            }
          } else {
            if (code == 48 || code == 49) {
              currentByte = (currentByte << 1) | (code == 49 ? 1 : 0);
              bitsInByte++;
              if (bitsInByte == 8) {
                pending.addByte(currentByte);
                written++;
                currentByte = 0;
                bitsInByte = 0;
                if (pending.length >= 65536) flushBytes();
              }
            } else if (code != 10 && code != 13 && code != 32 && code != 9) {
              throw const FormatException('داده شامل نویسه‌ای غیر از صفر و یک است');
            }
          }
        }
      }

      if (!inBody || lines.length != 4) {
        throw const FormatException('سربرگ ناقص است');
      }
      if (bitsInByte != 0 || written != expectedBytes) {
        throw const FormatException('تعداد بیت‌ها با اندازه ثبت‌شده مطابقت ندارد');
      }
      final name = utf8.decode(base64Url.decode(lines[1].substring(5)));
      if (name.isEmpty || name.contains('/') || name.contains(r'\')) {
        throw const FormatException('نام فایل در سربرگ معتبر نیست');
      }
      flushBytes();
      await sink.flush();
      return DecodedFileInfo(name, written);
    } finally {
      await sink.close();
    }
  }
}
