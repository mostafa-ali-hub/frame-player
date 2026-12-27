/// Local search (sketch page 11).
///
/// Fast local search over the indexed library with Arabic normalization,
/// duration / size / format filters, and optional search history that
/// the user can clear at any time. Debounced input (300 ms).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/constants/app_constants.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/router/app_router.dart';
import 'package:frame/core/widgets/widgets.dart';

/// Search filters (all optional).
class SearchFilters {
  const SearchFilters({
    this.minDurationMs,
    this.maxDurationMs,
    this.minSizeBytes,
    this.maxSizeBytes,
    this.formats = const <String>[],
  });

  final int? minDurationMs;
  final int? maxDurationMs;
  final int? minSizeBytes;
  final int? maxSizeBytes;
  final List<String> formats;

  bool get isEmpty =>
      minDurationMs == null &&
      maxDurationMs == null &&
      minSizeBytes == null &&
      maxSizeBytes == null &&
      formats.isEmpty;

  SearchFilters copyWith({
    int? minDurationMs,
    int? maxDurationMs,
    int? minSizeBytes,
    int? maxSizeBytes,
    List<String>? formats,
  }) {
    return SearchFilters(
      minDurationMs: minDurationMs ?? this.minDurationMs,
      maxDurationMs: maxDurationMs ?? this.maxDurationMs,
      minSizeBytes: minSizeBytes ?? this.minSizeBytes,
      maxSizeBytes: maxSizeBytes ?? this.maxSizeBytes,
      formats: formats ?? this.formats,
    );
  }
}

class SearchState {
  const SearchState({
    this.query = '',
    this.filters = const SearchFilters(),
    this.results = const <Video>[],
    this.history = const <String>[],
    this.isSearching = false,
  });

  final String query;
  final SearchFilters filters;
  final List<Video> results;
  final List<String> history;
  final bool isSearching;

  SearchState copyWith({
    String? query,
    SearchFilters? filters,
    List<Video>? results,
    List<String>? history,
    bool? isSearching,
  }) {
    return SearchState(
      query: query ?? this.query,
      filters: filters ?? this.filters,
      results: results ?? this.results,
      history: history ?? this.history,
      isSearching: isSearching ?? this.isSearching,
    );
  }
}

/// Search history lives in the settings key/value store under
/// `search_history` (JSON-ish `|`-separated, max 20 entries).
/// It is only written when history collection is enabled.
class SearchController extends Notifier<SearchState> {
  Timer? _debounce;

  @override
  SearchState build() {
    ref.onDispose(() => _debounce?.cancel());
    unawaited(_loadHistory());
    return const SearchState();
  }

  Future<void> _loadHistory() async {
    final settings =
        await ref.read(settingsRepositoryProvider).load();
    if (!settings.collectSearchHistory) return;
    final String? stored = await ref
        .read(settingsRepositoryProvider)
        .readRaw('search_history');
    if (stored == null || stored.isEmpty) return;
    state = state.copyWith(
      history: stored.split('|').where((s) => s.isNotEmpty).toList(),
    );
  }

  Future<void> _saveHistory(List<String> history) async {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final settings = await settingsRepo.load();
    if (!settings.collectSearchHistory) return;
    await settingsRepo.writeRaw('search_history', history.join('|'));
  }

  void setQuery(String query) {
    state = state.copyWith(query: query);
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: AppConstants.searchDebounceMs),
      _runSearch,
    );
  }

  Future<void> _runSearch() async {
    final String query = state.query.trim();
    if (query.isEmpty && state.filters.isEmpty) {
      state = state.copyWith(results: <Video>[], isSearching: false);
      return;
    }
    state = state.copyWith(isSearching: true);
    final List<Video> results =
        await ref.read(searchRepositoryProvider).search(
              query,
              minDurationMs: state.filters.minDurationMs,
              maxDurationMs: state.filters.maxDurationMs,
              minSizeBytes: state.filters.minSizeBytes,
              maxSizeBytes: state.filters.maxSizeBytes,
              formats: state.filters.formats.isEmpty
                  ? null
                  : state.filters.formats,
            );
    state = state.copyWith(results: results, isSearching: false);
    if (query.isNotEmpty) {
      await _recordQuery(query);
    }
  }

  Future<void> _recordQuery(String query) async {
    final List<String> history = <String>[
      query,
      ...state.history.where((String h) => h != query),
    ].take(20).toList();
    state = state.copyWith(history: history);
    await _saveHistory(history);
  }

  void setFilters(SearchFilters filters) {
    state = state.copyWith(filters: filters);
    unawaited(_runSearch());
  }

  Future<void> clearHistory() async {
    state = state.copyWith(history: <String>[]);
    await _saveHistory(<String>[]);
  }
}

final NotifierProvider<SearchController, SearchState>
    searchControllerProvider =
    NotifierProvider<SearchController, SearchState>(SearchController.new);

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _queryController = TextEditingController();

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final SearchState state = ref.watch(searchControllerProvider);
    final SearchController controller =
        ref.read(searchControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.searchTitle)),
      body: Column(
        children: <Widget>[
          // The field lives in the body, inset from the top edge and both
          // sides, so it never sits flush against the status bar. Clearing the
          // text is a control inside the field.
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
            child: TextField(
              autofocus: true,
              controller: _queryController,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                hintMaxLines: 1,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: state.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _queryController.clear();
                          controller.setQuery('');
                        },
                      ),
              ),
              textInputAction: TextInputAction.search,
              onChanged: controller.setQuery,
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showFilters(context, ref, state.filters),
                    icon: const Icon(Icons.tune, size: 18),
                    label: Text(l10n.filter),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _SearchBody(state: state)),
        ],
      ),
    );
  }

  Future<void> _showFilters(
    BuildContext context,
    WidgetRef ref,
    SearchFilters current,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final SearchFilters? next = await showModalBottomSheet<SearchFilters>(
      context: context,
      builder: (BuildContext context) {
        SearchFilters draft = current;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.filter,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.filterFormat),
                    Wrap(
                      spacing: 8,
                      children: <Widget>[
                        for (final String format
                            in AppConstants.videoExtensions)
                          FilterChip(
                            label: Text(format.toUpperCase()),
                            selected: draft.formats.contains(format),
                            onSelected: (bool selected) {
                              setState(() {
                                final List<String> formats =
                                    List<String>.from(draft.formats);
                                if (selected) {
                                  formats.add(format);
                                } else {
                                  formats.remove(format);
                                }
                                draft =
                                    draft.copyWith(formats: formats);
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: <Widget>[
                        TextButton(
                          onPressed: () =>
                              Navigator.of(context).pop(const SearchFilters()),
                          child: Text(l10n.clearFilters),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: () =>
                              Navigator.of(context).pop(draft),
                          child: Text(l10n.done),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (next != null) {
      ref.read(searchControllerProvider.notifier).setFilters(next);
    }
  }
}

class _SearchBody extends ConsumerWidget {
  const _SearchBody({required this.state});

  final SearchState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (state.isSearching) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.query.isEmpty && state.filters.isEmpty) {
      if (state.history.isEmpty) {
        return EmptyState(
          icon: Icons.search,
          title: l10n.searchTitle,
          body: l10n.noSearchHistory,
        );
      }
      return ListView(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.searchHistory,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(searchControllerProvider.notifier)
                      .clearHistory(),
                  child: Text(l10n.clearSearchHistory),
                ),
              ],
            ),
          ),
          for (final String entry in state.history)
            ListTile(
              leading: const Icon(Icons.history),
              title: Text(entry),
              onTap: () => ref
                  .read(searchControllerProvider.notifier)
                  .setQuery(entry),
            ),
        ],
      );
    }
    if (state.results.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: l10n.noResults,
        body: l10n.noResultsBody,
      );
    }
    return ListView.builder(
      itemCount: state.results.length,
      itemBuilder: (BuildContext context, int index) {
        final Video video = state.results[index];
        return VideoListTile(
          video: video,
          onTap: () => context.push(
            '/player',
            extra: PlayerArgs(videoId: video.id),
          ),
        );
      },
    );
  }
}
