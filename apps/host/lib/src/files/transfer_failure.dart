/// A transfer or folder request that can't go on. [code] is sent to the phone as is; the
/// possible values are listed at `FileResult`.
class TransferFailure implements Exception {
  const TransferFailure(this.code);

  final String code;

  @override
  String toString() => 'TransferFailure($code)';
}
