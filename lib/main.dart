import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const GtfApp());

class GtfApp extends StatefulWidget {
  const GtfApp({super.key});
  @override State<GtfApp> createState() => _GtfAppState();
}
class _GtfAppState extends State<GtfApp> {
  ThemeMode mode = ThemeMode.dark;
  @override Widget build(BuildContext context) => MaterialApp(
    title: 'GTF Downloader', debugShowCheckedModeBanner: false, themeMode: mode,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff087cff)), useMaterial3: true),
    darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff168bff), brightness: Brightness.dark), scaffoldBackgroundColor: const Color(0xff07101f), useMaterial3: true),
    home: GtfHome(mode: mode, onMode: (v) => setState(() => mode = v)),
  );
}

class Task {
  Task(this.name, this.file) : token = CancelToken();
  final String name; final File file; final CancelToken token;
  int received = 0, total = -1; bool done = false, active = true;
  double get fraction => total > 0 ? (received / total).clamp(0, 1) : 0;
}

class GtfHome extends StatefulWidget {
  const GtfHome({super.key, required this.mode, required this.onMode});
  final ThemeMode mode; final ValueChanged<ThemeMode> onMode;
  @override State<GtfHome> createState() => _GtfHomeState();
}
class _GtfHomeState extends State<GtfHome> {
  final url = TextEditingController();
  final dio = Dio();
  final tasks = <Task>[];
  Directory? folder;
  int page = 0;
  bool wifiLock = false;
  String status = 'آدرس مستقیم فایل را وارد کن.';
  @override void initState() { super.initState(); _initFolder(); }
  Future<void> _initFolder() async {
    final d = await getApplicationDocumentsDirectory();
    folder = Directory(d.path + '/GTF Downloads');
    await folder!.create(recursive: true);
    if (mounted) setState(() {});
  }
  @override void dispose() { url.dispose(); dio.close(force: true); super.dispose(); }
  String _name(String value) {
    final u = Uri.tryParse(value);
    var n = u != null && u.pathSegments.isNotEmpty ? Uri.decodeComponent(u.pathSegments.last) : 'download';
    if (n.isEmpty) n = 'download';
    return n.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }
  String _size(int n) {
    if (n < 0) return 'نامشخص';
    if (n < 1024) return '$n B';
    if (n < 1048576) return (n / 1024).toStringAsFixed(1) + ' KB';
    if (n < 1073741824) return (n / 1048576).toStringAsFixed(1) + ' MB';
    return (n / 1073741824).toStringAsFixed(2) + ' GB';
  }
  void _msg(String s) {
    if (!mounted) return;
    setState(() => status = s);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }
  Future<void> download() async {
    final value = url.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      _msg('نشانی معتبر HTTP یا HTTPS وارد کن.'); return;
    }
    if (wifiLock) { _msg('قفل وای‌فای روشن است؛ در این نسخه اتصال وای‌فای خودکار تشخیص داده نمی‌شود.'); return; }
    if (folder == null) { _msg('پوشه ذخیره‌سازی آماده نیست.'); return; }
    final name = _name(value);
    final file = File(folder!.path + '/' + name);
    if (await file.exists()) { _msg('فایلی با این نام از قبل وجود دارد.'); return; }
    final task = Task(name, file);
    setState(() { tasks.insert(0, task); url.clear(); status = 'در حال دانلود ' + name; });
    try {
      final response = await dio.download(value, file.path, cancelToken: task.token, deleteOnError: true,
        onReceiveProgress: (a, b) { if (mounted) setState(() { task.received = a; task.total = b; }); });
      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        if (mounted) setState(() { task.done = true; task.active = false; status = 'دانلود کامل شد: ' + name; });
      } else { throw Exception('HTTP ' + (response.statusCode?.toString() ?? 'unknown')); }
    } on DioException catch (e) {
      if (mounted) setState(() { task.active = false; status = CancelToken.isCancel(e) ? 'دانلود متوقف شد.' : 'خطا: ' + (e.message ?? 'ارتباط ناموفق'); });
    } catch (e) { if (mounted) setState(() { task.active = false; status = 'خطا: ' + e.toString(); }); }
  }
  Future<List<FileSystemEntity>> getFiles() async {
    if (folder == null || !await folder!.exists()) return [];
    return folder!.list().toList();
  }
  Future<void> compress() async {
    final result = await FilePicker.platform.pickFiles(withData: false);
    if (result == null || result.files.single.path == null || folder == null) return;
    final src = File(result.files.single.path!);
    final name = src.path.split(Platform.pathSeparator).last;
    final out = File(folder!.path + '/' + name + '.gz');
    try { await src.openRead().transform(gzip.encoder).pipe(out.openWrite()); _msg('فایل GZIP بدون افت ساخته شد: ' + name + '.gz'); }
    catch (e) { _msg('خطای فشرده‌سازی: ' + e.toString()); }
  }
  Future<void> restore() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['gz'], withData: false);
    if (result == null || result.files.single.path == null || folder == null) return;
    final src = File(result.files.single.path!);
    final name = src.path.split(Platform.pathSeparator).last.replaceFirst(RegExp(r'\.gz$'), '');
    try { await src.openRead().transform(gzip.decoder).pipe(File(folder!.path + '/' + name).openWrite()); _msg('بازیابی فایل کامل شد: ' + name); }
    catch (e) { _msg('خطای بازیابی: ' + e.toString()); }
  }
  Widget metric(String label, String value, IconData icon) => Card(child: ListTile(leading: CircleAvatar(child: Icon(icon)), title: Text(label), trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))));
  Widget home() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xff0756c9), Color(0xff08a9e8)])), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.download_for_offline, color: Colors.white, size: 38), const SizedBox(height: 12),
      const Text('دانلود سریع و مدیریت هوشمند', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      TextField(controller: url, keyboardType: TextInputType.url, textDirection: TextDirection.ltr, decoration: InputDecoration(filled: true, fillColor: Colors.white, hintText: 'https://example.com/video.mp4', hintStyle: const TextStyle(color: Colors.black45), prefixIcon: const Icon(Icons.link, color: Colors.black54), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
      const SizedBox(height: 12), SizedBox(width: double.infinity, child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xff04152e), foregroundColor: Colors.white), onPressed: download, icon: const Icon(Icons.download), label: const Text('شروع دانلود')))
    ])),
    const SizedBox(height: 14),
    metric('دانلودهای ثبت‌شده', tasks.length.toString(), Icons.downloading),
    metric('دانلودهای کامل', tasks.where((t) => t.done).length.toString(), Icons.check_circle),
    metric('وضعیت', status, Icons.info_outline),
    const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('توجه: فشرده‌سازی پس از دانلود، مصرف اینترنت را کاهش نمی‌دهد. صرفه‌جویی واقعی نیازمند ارائه نسخه کم‌حجم‌تر از طرف سرور است.')))
  ]);
  Widget downloadsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('دانلودها', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    if (tasks.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Text('هنوز دانلودی وجود ندارد.', textAlign: TextAlign.center)),
    ...tasks.map((t) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
      Row(children: [const Icon(Icons.insert_drive_file), const SizedBox(width: 8), Expanded(child: Text(t.name, overflow: TextOverflow.ellipsis)), Icon(t.done ? Icons.check_circle : Icons.downloading)]),
      const SizedBox(height: 10), LinearProgressIndicator(value: t.total > 0 ? t.fraction : null),
      Row(children: [Text(_size(t.received) + ' / ' + _size(t.total)), const Spacer(), if (t.active) TextButton(onPressed: () { t.token.cancel('user'); setState(() => t.active = false); }, child: const Text('توقف'))])
    ]))))
  ]);
  Widget filesPage() => FutureBuilder<List<FileSystemEntity>>(future: getFiles(), builder: (context, snap) {
    final list = snap.data ?? [];
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('مدیریت فایل‌ها', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      Text(folder?.path ?? 'در حال آماده‌سازی'), const SizedBox(height: 12),
      if (list.isEmpty) const Text('پوشه دانلود خالی است.'),
      ...list.map((e) => ListTile(leading: const Icon(Icons.insert_drive_file), title: Text(e.path.split(Platform.pathSeparator).last), trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { await File(e.path).delete(); setState(() {}); })))
    ]);
  });
  Widget compressionPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('فشرده‌سازی هوشمند', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8), const Text('در نسخه اول، فشرده‌سازی عمومی GZIP بدون افت کیفیت ارائه شده است. تبدیل اختصاصی ویدئو و تصویر هنوز اضافه نشده.'),
    Card(child: ListTile(leading: const Icon(Icons.archive), title: const Text('فشرده‌سازی فایل به GZIP'), subtitle: const Text('انتخاب فایل و ساخت نسخه .gz'), onTap: compress)),
    Card(child: ListTile(leading: const Icon(Icons.unarchive), title: const Text('بازگردانی فایل GZIP'), subtitle: const Text('استخراج فایل .gz'), onTap: restore)),
    const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('GZIP بدون افت است؛ اما برای MP4، ZIP و APK که از قبل فشرده‌اند، کاهش حجم تضمین نمی‌شود.')))
  ]);
  Widget statsPage() {
    final bytes = tasks.fold<int>(0, (sum, t) => sum + t.received);
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('آمار مصرف اینترنت', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      metric('داده دریافتی این نشست', _size(bytes), Icons.data_usage),
      metric('دانلودهای کامل', tasks.where((t) => t.done).length.toString(), Icons.task_alt),
      const Text('این آمار بایت‌های دریافت‌شده توسط برنامه را نشان می‌دهد و معادل محاسبه اپراتور نیست.')
    ]);
  }
  Widget settingsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('تنظیمات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    SwitchListTile(value: wifiLock, onChanged: (v) => setState(() => wifiLock = v), title: const Text('فقط وای‌فای'), subtitle: const Text('قفل دستی؛ تشخیص خودکار نوع شبکه در نسخه بعدی اضافه می‌شود.')),
    SegmentedButton<ThemeMode>(segments: const [ButtonSegment(value: ThemeMode.dark, label: Text('تیره'), icon: Icon(Icons.dark_mode)), ButtonSegment(value: ThemeMode.light, label: Text('روشن'), icon: Icon(Icons.light_mode))], selected: {widget.mode}, onSelectionChanged: (v) => widget.onMode(v.first)),
    ListTile(leading: const Icon(Icons.folder), title: const Text('محل ذخیره‌سازی'), subtitle: Text(folder?.path ?? 'آماده‌سازی...')),
    const ListTile(leading: Icon(Icons.info_outline), title: Text('GTF Downloader'), subtitle: Text('نسخه 1.0 • اندروید'))
  ]);
  @override Widget build(BuildContext context) {
    final views = [home(), downloadsPage(), filesPage(), compressionPage(), statsPage(), settingsPage()];
    return Scaffold(
      appBar: AppBar(title: const Text('GTF Downloader', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: () => setState(() => page = 5), icon: const Icon(Icons.settings))]),
      body: SafeArea(child: IndexedStack(index: page, children: views)),
      bottomNavigationBar: NavigationBar(selectedIndex: page, onDestinationSelected: (v) => setState(() => page = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.home), label: 'خانه'),
        NavigationDestination(icon: Icon(Icons.download), label: 'دانلودها'),
        NavigationDestination(icon: Icon(Icons.folder), label: 'فایل‌ها'),
        NavigationDestination(icon: Icon(Icons.compress), label: 'فشرده‌سازی'),
        NavigationDestination(icon: Icon(Icons.data_usage), label: 'آمار'),
        NavigationDestination(icon: Icon(Icons.tune), label: 'تنظیمات')
      ])
    );
  }
}
