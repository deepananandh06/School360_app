import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/models/staff_models.dart';

/// "Load more" paging for a screen that lists one paged endpoint.
mixin PagedState<W extends StatefulWidget, T> on State<W> {
  List<T>? items;
  String? error;
  int _nextPage = 0;
  bool _hasMore = false;
  bool _loadingMore = false;
  // Bumped by reload() so a slow "load more" cannot append to a fresh list.
  int _generation = 0;

  Future<PageResult<T>> fetchPage(int page);

  Future<void> reload() {
    _generation++;
    _nextPage = 0;
    _loadingMore = false;
    return _fetch();
  }

  Future<void> _fetch() async {
    final generation = _generation;
    final page = _nextPage;
    setState(() => error = null);
    try {
      final result = await fetchPage(page);
      if (!mounted || generation != _generation) return;
      setState(() {
        items = [if (page > 0) ...?items, ...result.content];
        _nextPage = page + 1;
        _hasMore = _nextPage < result.totalPages;
      });
    } catch (e) {
      if (mounted && generation == _generation) setState(() => error = describeApiError(e));
    }
  }

  Widget loadMoreButton() {
    if (!_hasMore) return const SizedBox.shrink();
    return Center(
      child: TextButton(
        onPressed: _loadingMore
            ? null
            : () async {
                setState(() => _loadingMore = true);
                await _fetch();
                if (mounted) setState(() => _loadingMore = false);
              },
        child: Text(_loadingMore ? 'Loading...' : 'Load more'),
      ),
    );
  }
}
