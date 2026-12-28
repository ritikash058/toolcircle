import 'package:supabase_flutter/supabase_flutter.dart';

String formatAppError(Object error) {
  if (error is AuthException) {
    return error.message;
  }
  if (error is PostgrestException) {
    return error.message;
  }
  if (error is StorageException) {
    return error.message;
  }
  final text = error.toString();
  if (text.startsWith('Exception: ')) {
    return text.substring('Exception: '.length);
  }
  return text;
}
