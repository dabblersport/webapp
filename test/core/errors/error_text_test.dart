import 'dart:async';
import 'dart:io';

import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthApiException, AuthRetryableFetchException, PostgrestException;

/// The text the user saw above Retry on Home > Nearby.
const String kSeenOnDevice =
    'ClientException with SocketException: Connection reset by peer '
    '(OS Error: Connection reset by peer, errno = 54), '
    'address = project.supabase.co, port = 55279, '
    'uri=https://project.supabase.co/rest/v1/posts?select=id%2Ccreated_at'
    '&limit=1000';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    final l = lookupAppLocalizations(locale);

    group('[${locale.languageCode}]', () {
      final connection = <String, Object>{
        'socket reset': const SocketException('Connection reset by peer'),
        'host lookup': const SocketException('Failed host lookup: x'),
        'client exception': ClientException('Connection closed'),
        'the device report': ClientException(kSeenOnDevice),
        'the device report as text': Exception(kSeenOnDevice),
        'timeout': TimeoutException('x', const Duration(seconds: 15)),
        'browser fetch': ClientException('Failed to fetch'),
        'browser fetch as text': Exception('TypeError: Failed to fetch'),
        'browser XHR': Exception('XMLHttpRequest error.'),
        'auth without a link': AuthRetryableFetchException(message: 'x'),
        'Failure.from': Failure.from(const SocketException('x')),
        'NetworkFailure': const NetworkFailure(),
        'TimeoutFailure': const TimeoutFailure(),
        'a failure that only quotes it': const UnknownFailure(
          message: 'Failed to get venues: SocketException: Connection refused',
        ),
        'a failure that carries it': const ServerFailure(
          message: 'Database error',
          cause: SocketException('x'),
        ),
        'wrapped twice': Exception('OTP failed: Exception: $kSeenOnDevice'),
      };
      connection.forEach((name, error) {
        test('$name says it is the connection', () {
          expect(errorText(l, error, fallback: 'own'), l.error_connection);
          expect(errorDetail(l, error), l.error_connection);
        });
      });

      final other = <String, Object?>{
        'a Postgrest error': const PostgrestException(
          message: 'column posts.foo does not exist',
          code: '42703',
        ),
        'an auth error': AuthApiException('Invalid login credentials'),
        'an unknown error': StateError('boom'),
        'nothing': null,
        'a Dart type error': TypeError(),
        'a server failure': const ServerFailure(message: 'relation "x"'),
        'a validation failure from an exception': ValidationFailure(
          message: 'Invalid profile data: duplicate key value',
          cause: Exception('x'),
        ),
        'a validation failure that is a code': const ValidationFailure(
          message: 'sport_not_challenge',
        ),
        'a constraint message': const ValidationFailure(
          message: 'new row for relation "posts" violates check constraint',
        ),
      };
      other.forEach((name, error) {
        test('$name says what the screen says, else the general line', () {
          expect(errorText(l, error, fallback: 'own'), 'own');
          expect(errorText(l, error), l.error_generic);
          expect(errorDetail(l, error), isNull);
        });
      });

      test("the app's own words survive", () {
        expect(
          errorText(l, UserFacingException(l.acct_password_err_incorrect)),
          l.acct_password_err_incorrect,
        );
        expect(
          errorText(l, const ValidationFailure(message: 'Venue name is short')),
          'Venue name is short',
        );
      });

      test('account refusals keep their own message', () {
        String of(String text) =>
            authErrorText(l, Exception('Update failed: $text'), fallback: 'x');
        expect(of('code: same_password'), l.acct_password_err_same);
        expect(of('code: weak_password'), l.acct_password_err_weak);
        expect(of('code: email_exists'), l.acct_email_taken);
        expect(of('email_address_invalid'), l.acct_email_invalid);
        expect(
          of('For security purposes, you can only request this after 30s'),
          l.set_password_rate_limit,
        );
        expect(of('over_email_send_rate_limit'), l.set_password_rate_limit);
        expect(of('something else'), 'x');
        expect(of(kSeenOnDevice), l.error_connection);
      });
    });
  }
}
