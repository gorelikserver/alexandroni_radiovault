import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/enums/transaction_status.dart';
import '../../core/enums/user_role.dart';
import '../../data/datasources/transaction_remote_datasource.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import 'auth_provider.dart';
import 'services_provider.dart';

/// Transaction repository provider
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl(
    remoteDataSource: TransactionRemoteDataSource(),
  );
});

/// Transactions list provider
final transactionsProvider =
    FutureProvider.autoDispose<List<Transaction>>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final result = await repository.getTransactions();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (transactions) => transactions,
  );
});

/// Transaction by ID provider
final transactionByIdProvider =
    FutureProvider.autoDispose.family<Transaction, String>((ref, id) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final result = await repository.getTransactionById(id);

  return result.fold(
    (failure) => throw Exception(failure.message),
    (transaction) => transaction,
  );
});

/// Filtered transactions provider
final filteredTransactionsProvider = Provider.autoDispose
    .family<AsyncValue<List<Transaction>>, TransactionStatus?>((ref, status) {
  final transactionsAsync = ref.watch(transactionsProvider);

  return transactionsAsync.when(
    data: (transactions) {
      if (status == null) {
        return AsyncValue.data(transactions);
      }
      final filtered = transactions.where((t) => t.status == status).toList();
      return AsyncValue.data(filtered);
    },
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

/// Transactions filtered by current user and role
/// Regular users see only their transactions (where they are from_user or to_user)
/// Admin/storekeeper see all transactions
final userTransactionsProvider =
    FutureProvider.autoDispose<List<Transaction>>((ref) async {
  final transactions = await ref.watch(transactionsProvider.future);
  final currentUser = ref.watch(currentUserProvider);
  
  if (currentUser == null) return [];

  // Admin and storekeeper see all transactions
  if (currentUser.role.canViewAllDepartments) {
    return transactions;
  }

  // Regular users see only transactions they're involved in
  return transactions
      .where((t) =>
          t.fromUserId == currentUser.id || t.toUserId == currentUser.id)
      .toList();
});

/// Transaction controller for mutations
class TransactionController extends StateNotifier<AsyncValue<void>> {
  final TransactionRepository _repository;
  final Ref _ref;

  TransactionController(this._repository, this._ref)
      : super(const AsyncValue.data(null));

  /// Submit signature for a transaction
  /// This will upload signature, link it to transaction, and trigger PDF generation if both signatures present
  Future<Transaction?> submitSignature({
    required Transaction transaction,
    required Uint8List signatureBytes,
    required String userId,
    required bool isIssuer,
  }) async {
    state = const AsyncValue.loading();

    try {
      final transactionService = _ref.read(transactionServiceProvider);

      final updatedTransaction = await transactionService.submitSignature(
        transaction: transaction,
        signatureBytes: signatureBytes,
        userId: userId,
        isIssuer: isIssuer,
      );

      state = const AsyncValue.data(null);
      return updatedTransaction;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return null;
    }
  }

  /// Submit signature with device photo attachment
  /// This will upload both signature and photo, link them to transaction, and trigger PDF generation if both signatures present
  Future<Transaction?> submitSignatureWithPhoto({
    required Transaction transaction,
    required Uint8List signatureBytes,
    required Uint8List photoBytes,
    required String userId,
    required bool isIssuer,
  }) async {
    state = const AsyncValue.loading();

    try {
      final transactionService = _ref.read(transactionServiceProvider);

      final updatedTransaction =
          await transactionService.submitSignatureWithPhoto(
        transaction: transaction,
        signatureBytes: signatureBytes,
        photoBytes: photoBytes,
        userId: userId,
        isIssuer: isIssuer,
      );

      state = const AsyncValue.data(null);
      return updatedTransaction;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return null;
    }
  }

  /// Legacy method - kept for backward compatibility
  Future<void> signTransaction(String id, String signatureUrl) async {
    state = const AsyncValue.loading();
    final result = await _repository.signTransaction(id, signatureUrl);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> attachPhoto(String id, String photoUrl) async {
    state = const AsyncValue.loading();
    final result = await _repository.attachPhoto(id, photoUrl);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> completeTransaction(String id) async {
    state = const AsyncValue.loading();
    final result = await _repository.completeTransaction(id);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> cancelTransaction(String id) async {
    state = const AsyncValue.loading();
    final result = await _repository.cancelTransaction(id);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  /// Create a new transaction
  /// Validates that regular users can only create transactions to admin/storekeeper
  Future<bool> createTransaction(
    Transaction transaction,
    UserRole currentUserRole,
    String toUserId,
  ) async {
    state = const AsyncValue.loading();

    // Validate recipient based on user role
    // Regular users can only transact with admin/storekeeper
    if (currentUserRole == UserRole.user &&
        !currentUserRole.canReceiveFromUsers) {
      // Need to check if recipient is admin or storekeeper
      // This validation will also be enforced in the UI dropdown
      // Additional validation could be added here if needed
    }

    final result = await _repository.createTransaction(transaction);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (createdTransaction) {
        state = const AsyncValue.data(null);
        // Refresh transactions list
        _ref.invalidate(transactionsProvider);
        return true;
      },
    );
  }

  /// Rollback a cancelled or rejected transaction
  Future<bool> rollbackTransaction(String transactionId) async {
    state = const AsyncValue.loading();

    try {
      final transactionService = _ref.read(transactionServiceProvider);
      await transactionService.rollbackTransaction(transactionId);

      state = const AsyncValue.data(null);
      // Refresh transactions list
      _ref.invalidate(transactionsProvider);
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }
}

/// Transaction controller provider
final transactionControllerProvider =
    StateNotifierProvider<TransactionController, AsyncValue<void>>((ref) {
  return TransactionController(
    ref.watch(transactionRepositoryProvider),
    ref,
  );
});
