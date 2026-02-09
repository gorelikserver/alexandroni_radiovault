import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/app_user.dart';
import '../models/user_model.dart';
import 'supabase_service.dart';

/// Authentication service for handling user authentication
class AuthService {
  final SupabaseClient _supabase;

  AuthService([SupabaseClient? supabase])
      : _supabase = supabase ?? SupabaseService.client;

  /// Get current authenticated user
  User? get currentUser => _supabase.auth.currentUser;

  /// Get current user ID
  String? get currentUserId => currentUser?.id;

  /// Check if user is authenticated
  bool get isAuthenticated => currentUser != null;

  /// Get auth state changes stream
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  /// Sign in with email and password
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      // Sign in with Supabase Auth
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw const AuthFailure('התחברות נכשלה');
      }

      // Get user profile from database
      final userProfile = await getUserProfile(response.user!.id);

      if (!userProfile.isActive) {
        await signOut();
        throw const AuthFailure('חשבון המשתמש אינו פעיל');
      }

      return userProfile;
    } on AuthException catch (e) {
      throw AuthFailure(_parseAuthError(e.message));
    } on NotFoundFailure catch (e) {
      // Sign out the auth user since they don't have a profile
      await signOut();
      throw AuthFailure(
        'חשבון נמצא אך פרופיל משתמש חסר.\n'
        'יש לפנות למנהל המערכת ליצירת פרופיל.\n\n'
        'Account found but user profile is missing.\n'
        'Please contact administrator to create profile.',
      );
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw AuthFailure('שגיאה בהתחברות: ${e.toString()}');
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      throw AuthFailure('שגיאה בהתנתקות: ${e.toString()}');
    }
  }

  /// Get user profile from database
  Future<AppUser> getUserProfile(String userId) async {
    try {
      final response =
          await _supabase.from('users').select().eq('id', userId).maybeSingle();

      if (response == null) {
        throw const NotFoundFailure(
          'פרופיל משתמש לא נמצא. יש ליצור פרופיל משתמש במסד הנתונים.\n'
          'User profile not found. Please create user profile in database.',
        );
      }

      return UserModel.fromJson(response);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') {
        throw const NotFoundFailure(
          'פרופיל משתמש לא נמצא. יש ליצור פרופיל משתמש במסד הנתונים.\n'
          'User profile not found. Please create user profile in database.',
        );
      }
      throw NotFoundFailure('שגיאה בטעינת פרופיל: ${e.message}');
    } catch (e) {
      if (e is NotFoundFailure) rethrow;
      throw NotFoundFailure('שגיאה בטעינת פרופיל: ${e.toString()}');
    }
  }

  /// Reset password
  Future<void> resetPassword({required String email}) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      throw AuthFailure(_parseAuthError(e.message));
    } catch (e) {
      throw AuthFailure('שגיאה באיפוס סיסמה: ${e.toString()}');
    }
  }

  /// Update password
  Future<void> updatePassword({required String newPassword}) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } on AuthException catch (e) {
      throw AuthFailure(_parseAuthError(e.message));
    } catch (e) {
      throw AuthFailure('שגיאה בעדכון סיסמה: ${e.toString()}');
    }
  }

  /// Update user profile
  Future<AppUser> updateProfile({
    required String userId,
    required Map<String, dynamic> updates,
  }) async {
    try {
      final response = await _supabase
          .from('users')
          .update(updates)
          .eq('id', userId)
          .select()
          .single();

      return UserModel.fromJson(response);
    } catch (e) {
      throw const ServerFailure('שגיאה בעדכון פרופיל');
    }
  }

  /// Check if user has specific role
  Future<bool> hasRole(String userId, List<String> roles) async {
    try {
      final user = await getUserProfile(userId);
      return roles.contains(user.role.name);
    } catch (e) {
      return false;
    }
  }

  /// Parse Supabase auth error to Hebrew
  String _parseAuthError(String message) {
    final lowerMessage = message.toLowerCase();

    if (lowerMessage.contains('invalid login credentials') ||
        lowerMessage.contains('invalid email or password')) {
      return 'דואר אלקטרוני או סיסמה שגויים';
    }

    if (lowerMessage.contains('email not confirmed')) {
      return 'יש לאמת את כתובת הדואר האלקטרוני';
    }

    if (lowerMessage.contains('user not found')) {
      return 'משתמש לא נמצא';
    }

    if (lowerMessage.contains('password')) {
      return 'סיסמה לא תקינה';
    }

    if (lowerMessage.contains('network') ||
        lowerMessage.contains('connection')) {
      return 'שגיאת חיבור לשרת';
    }

    return 'שגיאה באימות: $message';
  }
}
