import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/transaction.dart';

/// Transaction repository interface
abstract class TransactionRepository {
  Future<Either<Failure, List<Transaction>>> getTransactions();
  Future<Either<Failure, Transaction>> getTransactionById(String id);
  Future<Either<Failure, Transaction>> createTransaction(
      Transaction transaction);
  Future<Either<Failure, Transaction>> updateTransaction(
      Transaction transaction);
  Future<Either<Failure, void>> signTransaction(String id, String signatureUrl);
  Future<Either<Failure, void>> attachPhoto(String id, String photoUrl);
  Future<Either<Failure, void>> completeTransaction(String id);
  Future<Either<Failure, void>> cancelTransaction(String id);
}
