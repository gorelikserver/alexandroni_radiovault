import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/enums/transaction_status.dart';
import '../../data/datasources/transaction_remote_datasource.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';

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
final transactionByIdProvider = FutureProvider.autoDispose
    .family<Transaction, String>((ref, id) async {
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
      final filtered =
          transactions.where((t) => t.status == status).toList();
      return AsyncValue.data(filtered);
    },
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

/// Transaction controller for mutations
class TransactionController extends StateNotifier<AsyncValue<void>> {
  final TransactionRepository _repository;

  TransactionController(this._repository) : super(const AsyncValue.data(null));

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
}

/// Transaction controller provider
final transactionControllerProvider =
    StateNotifierProvider<TransactionController, AsyncValue<void>>((ref) {
  return TransactionController(ref.watch(transactionRepositoryProvider));
});
