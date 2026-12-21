import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data/app_links.dart';
import '../models/tarot_card.dart';
import '../theme/app_theme.dart';
import '../widgets/share_card.dart';
import '../widgets/starfield_background.dart';

/// Предпросмотр открытки «Карта дня» и отправка её картинкой.
class ShareCardScreen extends StatefulWidget {
  final TarotCard card;
  const ShareCardScreen({super.key, required this.card});

  @override
  State<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
  final GlobalKey _boundaryKey = GlobalKey();
  final DateTime _date = DateTime.now();
  bool _busy = false;

  String get _shareText =>
      '${widget.card.name}\n\n«${widget.card.keyMessage}»\n\nМоя карта дня в приложении «Таро дня»\n$appStoreUrl';

  Future<void> _shareImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final boundary = _boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('не удалось получить картинку');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/karta_dnya.png');
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: 'Моя карта дня в приложении «Таро дня»\n$appStoreUrl',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось подготовить открытку: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StarfieldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('Открытка', style: Theme.of(context).textTheme.titleLarge),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: FittedBox(
                    child: RepaintBoundary(
                      key: _boundaryKey,
                      child: ShareCardView(card: widget.card, date: _date),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _shareImage,
                      icon: _busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgDark),
                            )
                          : const Icon(Icons.ios_share, size: 18),
                      label: const Text('Поделиться открыткой'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.bgDark,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Share.share(_shareText),
                    child: const Text('Отправить только текстом'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
