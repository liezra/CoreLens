/// Immutable loading state for a data section. Stale values are kept while
/// refreshing and after a failed refresh so the UI never flashes empty.
class SectionState<T> {
  final T? value;
  final String? error;
  final bool loading;

  const SectionState({this.value, this.error, this.loading = false});

  const SectionState.loading({this.value}) : error = null, loading = true;

  const SectionState.ready(T this.value) : error = null, loading = false;

  const SectionState.failed({this.value, required String message})
      : error = message,
        loading = false;

  bool get hasValue => value != null;
  bool get hasError => error != null;

  SectionState<T> beginRefresh() => SectionState<T>(value: value, loading: true);
}
