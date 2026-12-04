import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
void main() => runApp(const ChangeViewerApp());
class ChangeViewerApp extends StatelessWidget {
 const ChangeViewerApp({super.key});
 @override Widget build(BuildContext context) => MaterialApp(title: '衛星影像變化比較', debugShowCheckedModeBanner: false, theme: ThemeData(colorSchemeSeed: const Color(0xFF176B68), useMaterial3: true), home: const ChangeViewerPage());
}
class ChangeViewerPage extends StatefulWidget {
 const ChangeViewerPage({super.key});
 @override State<ChangeViewerPage> createState() => _ChangeViewerPageState();
}
class _ChangeViewerPageState extends State<ChangeViewerPage> {
 final _picker = ImagePicker();
 Uint8List? _beforeBytes, _afterBytes, _overlayBytes;
 int _threshold = 24;
 double? _changedPercent;
 bool _busy = false;
 String? _message;
 Future<void> _pickImage({required bool before}) async {
  final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 640, maxHeight: 640);
  if (file == null) return;
  final bytes = await file.readAsBytes();
  setState(() { if (before) { _beforeBytes = bytes; } else { _afterBytes = bytes; } _overlayBytes = null; _changedPercent = null; _message = null; });
 }
 Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
 }
 Future<Uint8List> _makePng(Uint8List pixels, int width, int height) async {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(pixels, width, height, ui.PixelFormat.rgba8888, completer.complete, rowBytes: width * 4);
  final image = await completer.future;
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) throw StateError('無法產生結果影像');
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
 }
 Future<void> _analyze() async {
  if (_beforeBytes == null || _afterBytes == null) return;
  setState(() { _busy = true; _message = null; _overlayBytes = null; _changedPercent = null; });
  try {
   final first = await _decode(_beforeBytes!);
   final second = await _decode(_afterBytes!);
   if (first.width != second.width || first.height != second.height) {
    setState(() => _message = '兩張圖片尺寸不同。請使用尺寸與拍攝範圍相同、且已對齊的影像。');
    return;
   }
   final aData = await first.toByteData(format: ui.ImageByteFormat.rawRgba);
   final bData = await second.toByteData(format: ui.ImageByteFormat.rawRgba);
   if (aData == null || bData == null) throw StateError('無法讀取影像像素');
   final a = aData.buffer.asUint8List(aData.offsetInBytes, aData.lengthInBytes);
   final b = bData.buffer.asUint8List(bData.offsetInBytes, bData.lengthInBytes);
   final output = Uint8List(b.length);
   var changed = 0;
   final pixelCount = first.width * first.height;
   for (var i = 0; i < b.length; i += 4) {
    final delta = ((a[i] - b[i]).abs() + (a[i + 1] - b[i + 1]).abs() + (a[i + 2] - b[i + 2]).abs()) / 3;
    if (delta >= _threshold) {
     changed++;
     output[i] = ((b[i] + 255) / 2).round(); output[i + 1] = (b[i + 1] / 2).round(); output[i + 2] = (b[i + 2] / 2).round();
    } else { output[i] = b[i]; output[i + 1] = b[i + 1]; output[i + 2] = b[i + 2]; }
    output[i + 3] = 255;
   }
   final png = await _makePng(output, first.width, first.height);
   setState(() { _overlayBytes = png; _changedPercent = changed * 100 / pixelCount; });
  } catch (error) { setState(() => _message = '分析失敗：' + error.toString()); }
  finally { if (mounted) setState(() => _busy = false); }
 }
 Widget _imageCard(String title, Uint8List? bytes, VoidCallback onPick) => Card(clipBehavior: Clip.antiAlias, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
  Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 8), child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
  AspectRatio(aspectRatio: 1.35, child: bytes == null ? const Center(child: Icon(Icons.image_outlined, size: 42)) : Image.memory(bytes, fit: BoxFit.contain)),
  Padding(padding: const EdgeInsets.all(8), child: OutlinedButton.icon(onPressed: _busy ? null : onPick, icon: const Icon(Icons.add_photo_alternate_outlined), label: const Text('選擇圖片'))),
 ]));
 @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('衛星影像變化比較')), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
  const Text('選擇同一地區、不同時間且已對齊的兩張影像。程式會以像素差異標出可能變化。'),
  const SizedBox(height: 12),
  Row(children: [Expanded(child: _imageCard('較早影像', _beforeBytes, () => _pickImage(before: true))), const SizedBox(width: 8), Expanded(child: _imageCard('較新影像', _afterBytes, () => _pickImage(before: false)))]),
  Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
   Text('差異門檻：' + _threshold.toString() + '（越高越不容易標示）'),
   Slider(value: _threshold.toDouble(), min: 5, max: 100, divisions: 19, label: _threshold.toString(), onChanged: _busy ? null : (v) => setState(() => _threshold = v.round())),
   SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _busy || _beforeBytes == null || _afterBytes == null ? null : _analyze, icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.compare_arrows), label: Text(_busy ? '分析中…' : '開始比較'))),
  ]))),
  if (_message != null) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(_message!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
  if (_overlayBytes != null) Card(clipBehavior: Clip.antiAlias, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Padding(padding: const EdgeInsets.all(12), child: Text('可能變化區域（紅色）', style: Theme.of(context).textTheme.titleMedium)), Image.memory(_overlayBytes!, fit: BoxFit.contain), Padding(padding: const EdgeInsets.all(12), child: Text('超過門檻的像素比例：' + _changedPercent!.toStringAsFixed(2) + '%'))])),
  const SizedBox(height: 8),
  const Text('原型限制：這是像素差異示範，不是 LiteEfficientSAM-FG 模型，也不等於經驗證的地表變化偵測。光線、雲層、季節、配準誤差都可能造成誤判。', style: TextStyle(fontSize: 12)),
 ])));
}
