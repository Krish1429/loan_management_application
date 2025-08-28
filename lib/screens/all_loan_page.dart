import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_client.dart';

class AllLoansPage extends StatefulWidget {
  const AllLoansPage({super.key});

  @override
  State<AllLoansPage> createState() => _AllLoansPageState();
}

class _AllLoansPageState extends State<AllLoansPage> {
  List<Map<String, dynamic>> loans = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchLoans();
  }

  Future<void> fetchLoans() async {
    try {
      final response = await supabase
          .from('loans')
          .select('''
            *,
            referrer:user_profiles!loans_referred_by_fkey(id, username, shop_name, role, phone),
            merchant_documents(*)
          ''')
          .order('created_at', ascending: false);

      setState(() {
        loans = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });

      if (loans.isNotEmpty) {
        debugPrint('First loan record: ${loans[0]}');
      }
    } catch (e) {
      debugPrint('Error fetching loans: $e');
      setState(() => isLoading = false);
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.amber;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _updateLoanStatus(String loanId, String status) async {
    await supabase.from('loans').update({'status': status}).eq('id', loanId);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Loan $status successfully")),
      );
      fetchLoans();
      Navigator.pop(context);
    }
  }

  void _showLoanDetails(BuildContext context, Map<String, dynamic> loan) {
    final referrer = loan['referrer'];
    final documents =
        List<Map<String, dynamic>>.from(loan['merchant_documents'] ?? []);

    final borrowerName =
        "${loan['first_name'] ?? ''} ${loan['last_name'] ?? ''}".trim();
    final borrowerAddress = loan['address'] ?? 'N/A';

    String referrerName = 'Direct Application';
    if (referrer != null) {
      if (referrer['role'] == 'merchant') {
        referrerName =
            referrer['shop_name'] ?? referrer['username'] ?? 'Merchant';
      } else {
        referrerName = referrer['username'] ?? 'User';
      }
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.black,
        title: const Text("Loan Details", style: TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Name: $borrowerName',
                  style: const TextStyle(color: Colors.white)),
              Text('Address: $borrowerAddress',
                  style: const TextStyle(color: Colors.white)),
              Text('Amount: ₹${(loan['loan_amount'] ?? 0)}',
                  style: const TextStyle(color: Colors.white)),
              Text('Purpose: ${loan['loan_purpose'] ?? '-'}',
                  style: const TextStyle(color: Colors.white)),
              Text('Status: ${loan['status'] ?? '-'}',
                  style: const TextStyle(color: Colors.white)),
              Text('Referred By: $referrerName',
                  style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 16),
              const Text("Uploaded Documents:",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.white)),
              documents.isEmpty
                  ? const Text("No documents uploaded",
                      style: TextStyle(color: Colors.grey))
                  : Column(
                      children: documents.map((doc) {
                        final url = doc['file_url'] ?? '';
                        return ListTile(
                          leading: const Icon(Icons.insert_drive_file,
                              color: Colors.white),
                          title: Text(url.split('/').last,
                              style: const TextStyle(color: Colors.white)),
                          onTap: () {
                            debugPrint('Document URL: $url');
                          },
                        );
                      }).toList(),
                    ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text("Close", style: TextStyle(color: Colors.blue))),
          ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () =>
                  _updateLoanStatus(loan['id'].toString(), "approved"),
              child: const Text("Accept")),
          ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () =>
                  _updateLoanStatus(loan['id'].toString(), "rejected"),
              child: const Text("Reject")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text("All Loan Applications")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      headingRowColor: MaterialStateProperty.all(
                          theme.colorScheme.surfaceVariant),
                      columns: const [
                        DataColumn(label: Text('Borrower Name')),
                        DataColumn(label: Text('Address')),
                        DataColumn(label: Text('Amount')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Referrer')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: loans.map((loan) {
                        final referrer = loan['referrer'];

                        final name =
                            "${loan['first_name'] ?? ''} ${loan['last_name'] ?? ''}"
                                .trim();
                        final address = loan['address'] ?? 'N/A';
                        final amount = (loan['loan_amount'] ?? 0).toDouble();
                        final status = loan['status'] ?? 'pending';

                        String referrerName = 'Direct Application';
                        if (referrer != null) {
                          if (referrer['role'] == 'merchant') {
                            referrerName = referrer['shop_name'] ??
                                referrer['username'] ??
                                'Merchant';
                          } else {
                            referrerName = referrer['username'] ?? 'User';
                          }
                        }

                        return DataRow(cells: [
                          DataCell(Text(name)),
                          DataCell(Text(address)),
                          DataCell(Text('₹${amount.toStringAsFixed(2)}')),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getStatusColor(status).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(status,
                                style: TextStyle(
                                    color: _getStatusColor(status))),
                          )),
                          DataCell(Text(referrerName)),
                          DataCell(
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white),
                              onPressed: () => _showLoanDetails(context, loan),
                              child: const Text("View"),
                            ),
                          ),
                        ]);
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
