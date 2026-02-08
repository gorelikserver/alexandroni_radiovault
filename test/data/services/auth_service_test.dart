import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:radio_inventory/core/errors/failures.dart';
import 'package:radio_inventory/data/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockPostgrestQueryBuilder extends Mock
    implements PostgrestQueryBuilder<Map<String, dynamic>> {}

class MockPostgrestFilterBuilder extends Mock
    implements PostgrestFilterBuilder<Map<String, dynamic>> {}

class MockPostgrestTransformBuilder extends Mock
    implements PostgrestTransformBuilder<Map<String, dynamic>> {}

void main() {
  late AuthService authService;
  late MockSupabaseClient mockSupabase;
  late MockGoTrueClient mockAuth;
  late MockPostgrestQueryBuilder mockQueryBuilder;
  late MockPostgrestFilterBuilder mockFilterBuilder;
  late MockPostgrestTransformBuilder mockTransformBuilder;

  setUp(() {
    mockSupabase = MockSupabaseClient();
    mockAuth = MockGoTrueClient();
    mockQueryBuilder = MockPostgrestQueryBuilder();
    mockFilterBuilder = MockPostgrestFilterBuilder();
    mockTransformBuilder = MockPostgrestTransformBuilder();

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
        user: const User(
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

      // Mock database fetch for profile
      when(() => mockSupabase.from('users')).thenReturn(mockQueryBuilder);
      when(() => mockQueryBuilder.select()).thenReturn(mockFilterBuilder);
      when(() => mockFilterBuilder.eq('id', userId))
          .thenReturn(mockTransformBuilder);
      when(() => mockTransformBuilder.single())
          .thenAnswer((_) async => userData);

      final result = await authService.signIn(email: email, password: password);

      expect(result.id, userId);
      expect(result.email, email);
      verify(() =>
              mockAuth.signInWithPassword(email: email, password: password))
          .called(1);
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
        user: const User(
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

      when(() => mockSupabase.from('users')).thenReturn(mockQueryBuilder);
      when(() => mockQueryBuilder.select()).thenReturn(mockFilterBuilder);
      when(() => mockFilterBuilder.eq('id', userId))
          .thenReturn(mockTransformBuilder);
      when(() => mockTransformBuilder.single())
          .thenAnswer((_) async => inactiveUserData);

      when(() => mockAuth.signOut()).thenAnswer((_) async => {});

      expect(
        () => authService.signIn(email: email, password: password),
        throwsA(predicate(
            (e) => e is AuthFailure && e.message.contains('אינו פעיל'))),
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
