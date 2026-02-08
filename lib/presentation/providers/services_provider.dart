import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/services/storage_service.dart';
import '../../data/services/pdf_generator_service.dart';
import '../../data/services/transaction_service.dart';
import '../../data/services/supabase_service.dart';

/// Supabase client provider
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return SupabaseService.client;
});

/// Storage service provider
final storageServiceProvider = Provider<StorageService>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return StorageService(supabase);
});

/// PDF generator service provider
final pdfGeneratorServiceProvider = Provider<PDFGeneratorService>((ref) {
  return PDFGeneratorService();
});

/// Transaction service provider
final transactionServiceProvider = Provider<TransactionService>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  final storageService = ref.watch(storageServiceProvider);
  final pdfService = ref.watch(pdfGeneratorServiceProvider);

  return TransactionService(
    supabase,
    storageService,
    pdfService,
  );
});
