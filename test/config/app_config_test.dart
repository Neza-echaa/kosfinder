import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/config/app_config.dart';

void main() {
  group('AppConfig.validate', () {
    test('menerima URL https dan anon key yang valid', () {
      expect(
        () => AppConfig.validate(
          url: 'https://contoh.supabase.co',
          anonKey: 'anon-key-contoh',
        ),
        returnsNormally,
      );
    });

    test('melempar StateError bila URL kosong atau hanya spasi', () {
      expect(
        () => AppConfig.validate(url: '', anonKey: 'anon-key-contoh'),
        throwsStateError,
      );
      expect(
        () => AppConfig.validate(url: '   ', anonKey: 'anon-key-contoh'),
        throwsStateError,
      );
    });

    test('melempar StateError bila anon key kosong atau hanya spasi', () {
      expect(
        () => AppConfig.validate(
          url: 'https://contoh.supabase.co',
          anonKey: '',
        ),
        throwsStateError,
      );
      expect(
        () => AppConfig.validate(
          url: 'https://contoh.supabase.co',
          anonKey: '   ',
        ),
        throwsStateError,
      );
    });

    test('melempar StateError bila URL tidak memiliki skema http/https atau host', () {
      expect(
        () => AppConfig.validate(
          url: 'contoh.supabase.co',
          anonKey: 'anon-key-contoh',
        ),
        throwsStateError,
      );
      expect(
        () => AppConfig.validate(
          url: 'https://',
          anonKey: 'anon-key-contoh',
        ),
        throwsStateError,
      );
    });

    test('ensureConfigured melempar StateError saat dart-define kosong', () {
      expect(AppConfig.ensureConfigured, throwsStateError);
    });
  });
}
