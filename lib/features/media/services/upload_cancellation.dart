import 'package:dio/dio.dart';

class UploadCancellation {
  final CancelToken token = CancelToken();

  bool get isCancelled => token.isCancelled;

  void cancel() {
    if (!token.isCancelled) {
      token.cancel('Cancelled by the user.');
    }
  }
}