import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../supabase_client.dart';
import 'upload_documents_page.dart';

class ManageLoansPage extends StatefulWidget {
  const ManageLoansPage({super.key});

  @override
  State<ManageLoansPage> createState() => _ManageLoansPageState();
}

class _ManageLoansPageState extends State<ManageLoansPage> {
  List<Map<String, dynamic>> loans = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchLoans();
  }

  Future<void> fetchLoans() async {
    setState(() => isLoading = true);

    try {
      final data = await supabase
          .from('loans')
          .select('''
            *,
            borrower:user_profiles!loans_user_id_fkey(username, name, address, phone, email),
            referrer:user_profiles!fk_referred_by(username, name)
          ''')
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      setState(() {
        loans = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });

      for (final loan in loans) {
        print('Loan ID: ${loan['id']}');
        print('Borrower username: ${loan['borrower']?['username']}');
        print('Referrer username: ${loan['referrer']?['username']}');
      }
    } catch (e) {
      print('Error fetching loans: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> updateLoanStatus(String loanId, String status) async {
    try {
      await supabase
          .from('loans')
          .update({'status': status})
          .eq('id', loanId);

      fetchLoans();
      Navigator.of(context).pop();
    } catch (e) {
      print('Error updating loan: $e');
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.amber;
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void showLoanDetailsDialog(Map<String, dynamic> loan) {
    final borrower = loan['borrower'];
    final referrer = loan['referrer'];

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          'Loan Application Details',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Loan Info", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              Text("Amount: ₹${loan['loan_amount'] ?? '-'}", style: const TextStyle(color: Colors.white70)),
              Text("Purpose: ${loan['loan_purpose'] ?? '-'}", style: const TextStyle(color: Colors.white70)),
              Text("Status: ${loan['status'] ?? '-'}", style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              const Text("Borrower Info", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              Text("Name: ${borrower?['name'] ?? '-'}", style: const TextStyle(color: Colors.white70)),
              Text("Username: ${borrower?['username'] ?? '-'}", style: const TextStyle(color: Colors.white70)),
              Text("Phone: ${borrower?['phone'] ?? '-'}", style: const TextStyle(color: Colors.white70)),
              Text("Email: ${borrower?['email'] ?? '-'}", style: const TextStyle(color: Colors.white70)),
              Text("Address: ${borrower?['address'] ?? '-'}", style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              const Text("Referrer Info", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              Text(
                referrer != null ? "Referred by: ${referrer['username']}" : "Direct Application",
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => updateLoanStatus(loan['id'], 'rejected'),
            child: const Text("Reject", style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => updateLoanStatus(loan['id'], 'accepted'),
            child: const Text("Approve", style: TextStyle(color: Colors.green)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Close", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Manage Loan Applications'),
        backgroundColor: Colors.grey[900],
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width),
                child: DataTable(
                  headingRowColor: MaterialStateProperty.all(Colors.grey[900]),
                  dataRowColor: MaterialStateProperty.all(Colors.grey[850]),
                  columnSpacing: 24,
                  columns: const [
                    DataColumn(label: Text('Name', style: TextStyle(color: Colors.white))),
                    DataColumn(label: Text('Address', style: TextStyle(color: Colors.white))),
                    DataColumn(label: Text('Amount', style: TextStyle(color: Colors.white))),
                    DataColumn(label: Text('Status', style: TextStyle(color: Colors.white))),
                    DataColumn(label: Text('Merchant', style: TextStyle(color: Colors.white))),
                    DataColumn(label: Text('Actions', style: TextStyle(color: Colors.white))),
                  ],
                  rows: loans.map((loan) {
                    final borrower = loan['borrower'];
                    final referrer = loan['referrer'];
                    final status = loan['status'];

                    return DataRow(cells: [
                      DataCell(Text(borrower?['name'] ?? '-', style: const TextStyle(color: Colors.white))),
                      DataCell(Text(borrower?['address'] ?? '-', style: const TextStyle(color: Colors.white))),
                      DataCell(Text('₹${loan['loan_amount'] ?? 0}', style: const TextStyle(color: Colors.white))),
                      DataCell(Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: getStatusColor(status),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      )),
                      DataCell(Text(referrer?['username'] ?? '-', style: const TextStyle(color: Colors.white70))),
                      DataCell(Row(
                        children: [
                          ElevatedButton(
                            onPressed: () => showLoanDetailsDialog(loan),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[700]),
                            child: const Text("View"),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: status == 'accepted'
                                ? () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => UploadDocumentsPage(loanId: loan['id']),
                                      ),
                                    );
                                  }
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              disabledBackgroundColor: Colors.blueGrey,
                            ),
                            child: const Text('Upload Docs'),
                          ),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
    );
  }
}

















