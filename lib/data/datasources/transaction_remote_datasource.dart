import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/transaction.dart';
import '../models/transaction_model.dart';
import '../services/supabase_service.dart';

/// Remote data source for transactions using Supabase
class TransactionRemoteDataSource {
  final SupabaseClient _supabase;

  TransactionRemoteDataSource([SupabaseClient? supabase])
      : _supabase = supabase ?? SupabaseService.client;

  /// Get all transactions
  Future<List<Transaction>> getTransactions() async {
    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => TransactionModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch transactions: $e');
    }
  }

  /// Get transaction by ID
  Future<Transaction> getTransactionById(String id) async {
    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('id', id)
          .single();

      return TransactionModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch transaction: $e');
    }
  }

  /// Create new transaction
  Future<Transaction> createTransaction(Transaction transaction) async {
    try {
      final model = TransactionModel.fromEntity(transaction);
      final response = await _supabase
          .from('transactions')
          .insert(model.toJson(forCreate: true))
          .select()
          .single();

      return TransactionModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to create transaction: $e');
    }
  }

  /// Update transaction
  Future<Transaction> updateTransaction(Transaction transaction) async {
    try {
      final model = TransactionModel.fromEntity(transaction);
      final response = await _supabase
          .from('transactions')
          .update(model.toJson())
          .eq('id', transaction.id)
          .select()
          .single();

      return TransactionModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update transaction: $e');
    }
  }

  /// Sign transaction (user signature)
  Future<void> signTransaction(String id, String signatureUrl) async {
    try {
      await _supabase.from('transactions').update({
        'status': 'pending_receiver',
        'signed_at': DateTime.now().toIso8601String(),
      }).eq('id', id);

      // Create signature record
      await _supabase.from('signatures').insert({
        'transaction_id': id,
        'signature_url': signatureUrl,
        'signed_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to sign transaction: $e');
    }
  }

  /// Attach photo to transaction
  Future<void> attachPhoto(String id, String photoUrl) async {
    try {
      await _supabase.from('transactions').update({
        'status': 'pending_signatures',
      }).eq('id', id);

      // Create attachment record
      await _supabase.from('attachments').insert({
        'entity_type': 'transaction',
        'entity_id': id,
        'file_url': photoUrl,
        'file_type': 'image',
      });
    } catch (e) {
      throw Exception('Failed to attach photo: $e');
    }
  }

  /// Complete transaction
  Future<void> completeTransaction(String id) async {
    try {
      await _supabase.from('transactions').update({
        'status': 'completed',
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', id);
    } catch (e) {
      throw Exception('Failed to complete transaction: $e');
    }
  }

  /// Cancel transaction
  Future<void> cancelTransaction(String id) async {
    try {
      await _supabase.from('transactions').update({
        'status': 'cancelled',
      }).eq('id', id);
    } catch (e) {
      throw Exception('Failed to cancel transaction: $e');
    }
  }
}
