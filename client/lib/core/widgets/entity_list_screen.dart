import 'package:flutter/material.dart';

import '../api/api_client.dart';

/// Basit "yükle → listele → ekle" akışına sahip modüller (Müşteriler,
/// Taşeronlar, Puantaj, Şantiye Defteri, Faturalar, Bütçe, İş Programı) için
/// ortak liste ekranı iskeleti. Her modül kendi `loader`, `itemBuilder` ve
/// `onAdd` fonksiyonlarını verir.
class EntityListScreen<T> extends StatefulWidget {
  const EntityListScreen({
    super.key,
    required this.title,
    required this.loader,
    required this.itemBuilder,
    this.onAdd,
    this.addLabel = 'Yeni Ekle',
    this.emptyMessage = 'Kayıt bulunamadı',
    this.filterBar,
  });

  final String title;
  final Future<List<T>> Function() loader;
  final Widget Function(BuildContext context, T item, VoidCallback reload) itemBuilder;
  final Future<void> Function(BuildContext context, VoidCallback reload)? onAdd;
  final String addLabel;
  final String emptyMessage;

  /// Liste üstünde gösterilecek, verilen öğelere göre filtreleme gibi
  /// davranışlar için isteğe bağlı bir satır (ör. proje seçici).
  final Widget Function(BuildContext context, List<T> items, VoidCallback reload)? filterBar;

  @override
  State<EntityListScreen<T>> createState() => _EntityListScreenState<T>();
}

class _EntityListScreenState<T> extends State<EntityListScreen<T>> {
  late Future<List<T>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.loader();
  }

  void _reload() => setState(() => _future = widget.loader());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: widget.onAdd == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => widget.onAdd!(context, _reload),
              icon: const Icon(Icons.add),
              label: Text(widget.addLabel),
            ),
      body: FutureBuilder<List<T>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final message =
                snapshot.error is ApiException ? (snapshot.error as ApiException).message : 'Veriler yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final items = snapshot.data ?? [];
          return Column(
            children: [
              if (widget.filterBar != null) widget.filterBar!(context, items, _reload),
              Expanded(
                child: items.isEmpty
                    ? Center(child: Text(widget.emptyMessage, style: TextStyle(color: Colors.grey[600])))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) => widget.itemBuilder(context, items[index], _reload),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
