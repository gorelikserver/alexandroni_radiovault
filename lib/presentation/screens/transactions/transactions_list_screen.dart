import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/transaction_status.dart';
import '../../../core/enums/transaction_type.dart';
import '../../../domain/entities/transaction.dart';
import '../../../data/models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_display.dart';
import 'transaction_sign_screen.dart';
import 'transaction_photo_screen.dart';
import 'transaction_form_screen.dart';
import 'transaction_detail_screen.dart';

class TransactionsListScreen extends ConsumerStatefulWidget {
  const TransactionsListScreen({super.key});

  @override
  ConsumerState<TransactionsListScreen> createState() =>
      _TransactionsListScreenState();
}

class _TransactionsListScreenState
    extends ConsumerState<TransactionsListScreen> {
  String _searchQuery = '';
  TransactionStatus? _selectedStatus;
  TransactionType? _selectedType;

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsProvider);
    final currentUser = ref.watch(currentUserProvider);

    return Scaffold(
      floatingActionButton: currentUser?.canManageDevices == true
          ? FloatingActionButton.extended(
              heroTag: 'transaction_fab',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TransactionFormScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('תנועה חדשה'),
            )
          : null,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  AppTheme.primaryColor.withOpacity(0.1),
                  AppTheme.accentColor.withOpacity(0.05),
                ],
              ),
            ),
          ),
          // Content
          CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                pinned: true,
                expandedHeight: 120,
                backgroundColor: AppTheme.primaryColor,
                flexibleSpace: FlexibleSpaceBar(
                  title: const Text(
                    AppStrings.transactions,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  centerTitle: true,
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          AppTheme.primaryColor,
                          AppTheme.accentColor,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Search and Filter
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Search Bar
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'חפש לפי מספר תנועה או מחלקה',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        textAlign: TextAlign.right,
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value.toLowerCase();
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      // Status Filter
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Row(
                          children: [
                            FilterChip(
                              label: const Text('כל הסטטוסים'),
                              selected: _selectedStatus == null,
                              onSelected: (selected) {
                                setState(() {
                                  _selectedStatus = null;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            ...TransactionStatus.values.map((status) {
                              return Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: FilterChip(
                                  label: Text(status.hebrewName),
                                  selected: _selectedStatus == status,
                                  onSelected: (selected) {
                                    setState(() {
                                      _selectedStatus =
                                          selected ? status : null;
                                    });
                                  },
                                  selectedColor: status.color,
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Type Filter
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Row(
                          children: [
                            FilterChip(
                              label: const Text('כל הסוגים'),
                              selected: _selectedType == null,
                              onSelected: (selected) {
                                setState(() {
                                  _selectedType = null;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            ...TransactionType.values.map((type) {
                              return Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: FilterChip(
                                  label: Text(type.hebrewName),
                                  selected: _selectedType == type,
                                  onSelected: (selected) {
                                    setState(() {
                                      _selectedType = selected ? type : null;
                                    });
                                  },
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Transactions List
              transactionsAsync.when(
                data: (transactions) {
                  final filteredTransactions =
                      _filterTransactions(transactions);

                  if (filteredTransactions.isEmpty) {
                    return const SliverFillRemaining(
                      child: EmptyState(
                        icon: Icons.swap_horiz,
                        title: AppStrings.noTransactions,
                        message: 'לא נמצאו תנועות',
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final transaction = filteredTransactions[index];
                          return _buildTransactionCard(transaction, index);
                        },
                        childCount: filteredTransactions.length,
                      ),
                    ),
                  );
                },
                loading: () => const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (error, stack) => SliverFillRemaining(
                  child: ErrorDisplay(
                    message: error.toString(),
                    onRetry: () => ref.refresh(transactionsProvider),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Transaction> _filterTransactions(List<Transaction> transactions) {
    return transactions.where((transaction) {
      final matchesSearch = _searchQuery.isEmpty ||
          transaction.transactionNumber.toLowerCase().contains(_searchQuery) ||
          (transaction.department?.toLowerCase().contains(_searchQuery) ??
              false);

      final matchesStatus =
          _selectedStatus == null || transaction.status == _selectedStatus;

      final matchesType =
          _selectedType == null || transaction.transactionType == _selectedType;

      return matchesSearch && matchesStatus && matchesType;
    }).toList();
  }

  Widget _buildTransactionCard(Transaction transaction, int index) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 300 + (index * 50)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openTransactionDetail(transaction),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Colors.white,
                  transaction.status.color.withOpacity(0.05),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: transaction.status.color.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          transaction.status.hebrewName,
                          style: TextStyle(
                            color: transaction.status.color,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      // Transaction Number
                      Text(
                        transaction.transactionNumber,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Type Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      transaction.transactionType.hebrewName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Details
                  _buildDetailRow(
                    Icons.inventory_2_outlined,
                    'כמות',
                    transaction.quantity.toString(),
                  ),
                  if (transaction.department != null) ...[
                    const SizedBox(height: 8),
                    _buildDetailRow(
                      Icons.business_outlined,
                      'מחלקה',
                      transaction.department!,
                    ),
                  ],
                  const SizedBox(height: 8),
                  _buildDetailRow(
                    Icons.calendar_today,
                    'נוצר',
                    _formatDate(transaction.createdAt),
                  ),
                  // Action Button for pending transactions
                  if (transaction.status ==
                          TransactionStatus.pendingSignatures ||
                      transaction.status == TransactionStatus.draft) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _handleTransactionAction(transaction),
                        icon: const Icon(Icons.edit, size: 20),
                        label: const Text('חתום על התנועה'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (transaction.status ==
                      TransactionStatus.pendingReceiver) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _handleTransactionAction(transaction),
                        icon: const Icon(Icons.camera_alt, size: 20),
                        label: const Text('צרף תמונה'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.warningColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.right,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(width: 4),
        Icon(icon, size: 16, color: Colors.grey[600]),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _openTransactionDetail(Transaction transaction) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TransactionDetailScreen(
          transaction: transaction,
        ),
      ),
    );
    
    // Refresh if needed
    if (result == true) {
      ref.refresh(transactionsProvider);
    }
  }

  Future<void> _handleTransactionAction(Transaction transaction) async {
    if (transaction.status == TransactionStatus.pendingSignatures ||
        transaction.status == TransactionStatus.draft) {
      // Navigate to sign screen
      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => TransactionSignScreen(
            transaction: transaction,
          ),
        ),
      );
      if (result == true) {
        ref.refresh(transactionsProvider);
      }
    } else if (transaction.status == TransactionStatus.pendingReceiver) {
      // Navigate to photo screen
      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => TransactionPhotoScreen(
            transaction: transaction,
          ),
        ),
      );
      if (result == true) {
        ref.refresh(transactionsProvider);
      }
    }
  }
}
