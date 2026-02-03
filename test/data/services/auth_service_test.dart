import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:radio_inventory/core/errors/failures.dart';
import 'package:radio_inventory/data/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}
class MockGoTrueClient extends Mock implements GoTrueClient {}

void main() {
  late AuthService authService;
  late MockSupabaseClient mockSupabase;
  late MockGoTrueClient mockAuth;
  late _MockDatabaseChain mockDatabaseChain;

  setUp(() {
    mockSupabase = MockSupabaseClient();
    mockAuth = MockGoTrueClient();
    mockDatabaseChain = _MockDatabaseChain();

    when(() => mockSupabase.auth).thenReturn(mockAuth);
    authService = AuthService(mockSupabase);
  });

  group('AuthService', () {
    const email = 'test@example.com';
    const password = 'password123';
    const userId = 'user-123';

    final userData = {
      'id': userId,
      'email': email,
      'full_name': 'Test User',
      'role': 'user',
      'department': 'IT',
      'phone': '0501234567',
      'is_active': true,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    test('signIn returns AppUser on success', () async {
      // Mock Auth sign in
      final mockAuthResponse = AuthResponse(
        session: null,
        user: User(
          id: userId,
          appMetadata: {},
          userMetadata: {},
          aud: '',
          createdAt: '',
        ),
      );

      when(() => mockAuth.signInWithPassword(
        email: email,
        password: password,
      )).thenAnswer((_) async => mockAuthResponse);

      // Mock database fetch for profile using dynamic chain
      when(() => mockSupabase.from(any())).thenReturn(mockDatabaseChain);
      when(() => mockDatabaseChain.select()).thenReturn(mockDatabaseChain);
      when(() => mockDatabaseChain.eq(any(), any())).thenReturn(mockDatabaseChain);
      when(() => mockDatabaseChain.single()).thenReturn(mockDatabaseChain);

      final result = await authService.signIn(email: email, password: password);

      expect(result.id, userId);
      expect(result.email, email);
      verify(() => mockAuth.signInWithPassword(email: email, password: password)).called(1);
    });

    test('signIn throws AuthFailure on invalid credentials', () async {
      when(() => mockAuth.signInWithPassword(
        email: email,
        password: password,
      )).thenThrow(const AuthException('Invalid login credentials'));

      expect(
        () => authService.signIn(email: email, password: password),
        throwsA(isA<AuthFailure>()),
      );
    });

    test('signIn throws AuthFailure when user is inactive', () async {
       final inactiveUserData = Map<String, dynamic>.from(userData);
       inactiveUserData['is_active'] = false;

       final mockAuthResponse = AuthResponse(
        session: null,
        user: User(
          id: userId,
          appMetadata: {},
          userMetadata: {},
          aud: '',
          createdAt: '',
        ),
      );

      when(() => mockAuth.signInWithPassword(
        email: email,
        password: password,
      )).thenAnswer((_) async => mockAuthResponse);

      when(() => mockSupabase.from(any())).thenReturn(mockDatabaseChain);
      when(() => mockDatabaseChain.select()).thenReturn(mockDatabaseChain);
      when(() => mockDatabaseChain.eq(any(), any())).thenReturn(mockDatabaseChain);
      when(() => mockDatabaseChain.single()).thenReturn(mockDatabaseChain);
      
      when(() => mockAuth.signOut()).thenAnswer((_) async => {});

      expect(
        () => authService.signIn(email: email, password: password),
        throwsA(predicate((e) => e is AuthFailure && e.message.contains('אינו פעיל'))),
      );
      
      verify(() => mockAuth.signOut()).called(1);
    });

    test('signOut calls Supabase auth signOut', () async {
      when(() => mockAuth.signOut()).thenAnswer((_) async => {});

      await authService.signOut();

      verify(() => mockAuth.signOut()).called(1);
    });
  });
}

class _MockDatabaseChain extends Mock implements SupabaseQueryBuilder {
  Map<String, dynamic>? nextResponse;

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([String? columns]) => _Chain(this);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(String column, Object value) => _Chain(this);

  @override
  PostgrestTransformBuilder<Map<String, dynamic>> single() => _Chain(this);
}

class _Chain extends Mock implements PostgrestFilterBuilder<List<Map<String, dynamic>>>, PostgrestTransformBuilder<Map<String, dynamic>> {
  final _MockDatabaseChain parent;
  _Chain(this.parent);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(String column, Object value) => this as dynamic;

  @override
  PostgrestTransformBuilder<Map<String, dynamic>> single() => this as dynamic;

  @override
  Future<U> then<U>(FutureOr<U> Function(dynamic) onValue, {Function? onError}) {
    return Future.value(parent.nextResponse ?? {}).then((v) => onValue(v), onError: onError);
  }
}
