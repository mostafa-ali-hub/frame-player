/// Library screen state: sorting, layout and format filtering.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frame/core/domain/entities/entities.dart';

enum LibrarySort { name, dateAdded, duration, size }

enum LibraryLayout { grid, list }

class LibraryUiState {
  const LibraryUiState({
    this.sort = LibrarySort.dateAdded,
    this.layout = LibraryLayout.grid,
    this.formatFilter,
    this.onlyFavorites = false,
    this.onlyUnfinished = false,
  });

  final LibrarySort sort;
  final LibraryLayout layout;
  final String? formatFilter;
  final bool onlyFavorites;
  final bool onlyUnfinished;

  LibraryUiState copyWith({
    LibrarySort? sort,
    LibraryLayout? layout,
    String? formatFilter,
    bool? onlyFavorites,
    bool? onlyUnfinished,
    bool clearFormat = false,
  }) {
    return LibraryUiState(
      sort: sort ?? this.sort,
      layout: layout ?? this.layout,
      formatFilter: clearFormat ? null : (formatFilter ?? this.formatFilter),
      onlyFavorites: onlyFavorites ?? this.onlyFavorites,
      onlyUnfinished: onlyUnfinished ?? this.onlyUnfinished,
    );
  }
}

class LibraryController extends Notifier<LibraryUiState> {
  @override
  LibraryUiState build() => const LibraryUiState();

  void setSort(LibrarySort sort) {
    state = state.copyWith(sort: sort);
  }

  void toggleLayout() {
    state = state.copyWith(
      layout: state.layout == LibraryLayout.grid
          ? LibraryLayout.list
          : LibraryLayout.grid,
    );
  }

  void setFormatFilter(String? format) {
    if (format == null) {
      state = state.copyWith(clearFormat: true);
    } else {
      state = state.copyWith(formatFilter: format);
    }
  }

  void setOnlyFavorites(bool value) {
    state = state.copyWith(onlyFavorites: value);
  }

  void setOnlyUnfinished(bool value) {
    state = state.copyWith(onlyUnfinished: value);
  }
}

final NotifierProvider<LibraryController, LibraryUiState>
    libraryControllerProvider =
    NotifierProvider<LibraryController, LibraryUiState>(
  LibraryController.new,
);

/// Applies the current library UI state to a video list.
/// Pure function — unit tested.
List<Video> applyLibraryState(List<Video> videos, LibraryUiState ui) {
  Iterable<Video> out = videos;
  if (ui.onlyFavorites) {
    out = out.where((Video v) => v.isFavorite);
  }
  if (ui.onlyUnfinished) {
    out = out.where(
      (Video v) => v.progressFraction > 0 && v.progressFraction < 1,
    );
  }
  if (ui.formatFilter != null) {
    out = out.where((Video v) => v.extension == ui.formatFilter);
  }
  final List<Video> sorted = out.toList();
  switch (ui.sort) {
    case LibrarySort.name:
      sorted.sort(
        (Video a, Video b) =>
            a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    case LibrarySort.dateAdded:
      sorted.sort((Video a, Video b) => b.addedAt.compareTo(a.addedAt));
    case LibrarySort.duration:
      sorted.sort(
        (Video a, Video b) => b.duration.compareTo(a.duration),
      );
    case LibrarySort.size:
      sorted.sort((Video a, Video b) => b.sizeBytes.compareTo(a.sizeBytes));
  }
  return sorted;
}
