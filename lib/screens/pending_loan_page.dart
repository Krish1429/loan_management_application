import 'package:flutter/material.dart';
import '../supabase_client.dart';
import 'admin_dashboard.dart'; // make sure to import your admin dashboard screen

class PendingLoansPage extends StatefulWidget {
  const PendingLoansPage({super.key});

  @override
  State<PendingLoansPage> createState() => _PendingLoansPageState();
}

class _PendingLoansPageState extends State<PendingLoansPage> {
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
      final response = await supabase
          .from('loans')
          .select('''
            *,
            referrer:user_profiles!loans_referred_by_fkey(*),
            merchant_documents(*)
          ''')
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      setState(() {
        loans = List<Map<String, dynamic>>.from(response);
      });
    } catch (e) {
      debugPrint('Error fetching loans: $e');
      setState(() => loans = []);
    } finally {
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

  Future<void> updateLoanStatus(String loanId, String status) async {
    try {
      await supabase.from('loans').update({'status': status}).eq('id', loanId);
      fetchLoans();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Loan $status successfully')),
        );
      }
    } catch (e) {
      debugPrint('Error updating loan: $e');
    }
  }

  void showLoanDetails(Map<String, dynamic> loan) {
    final referrer = loan['referrer'];
    final documents = List<Map<String, dynamic>>.from(
      loan['merchant_documents'] ?? [],
    );

    final borrowerName =
        "${loan['first_name'] ?? ''} ${loan['last_name'] ?? ''}".trim();
    final borrowerPhone = loan['phone'] ?? '-';
    final borrowerEmail = loan['email'] ?? '-';
    final borrowerAddress = loan['address'] ?? '-';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.black,
        title: const Text(
          'Loan Details',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Amount: ₹${loan['loan_amount'] ?? 0}',
                  style: const TextStyle(color: Colors.white70)),
              Text('Purpose: ${loan['loan_purpose'] ?? '-'}',
                  style: const TextStyle(color: Colors.white70)),
              Text('Status: ${loan['status'] ?? '-'}',
                  style: const TextStyle(color: Colors.white70)),
              Text(
                  'Date: ${loan['created_at'] != null ? loan['created_at'].toString().substring(0, 10) : '-'}',
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              const Text("Borrower Info",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text("Name: $borrowerName",
                  style: const TextStyle(color: Colors.white70)),
              Text("Phone: $borrowerPhone",
                  style: const TextStyle(color: Colors.white70)),
              Text("Email: $borrowerEmail",
                  style: const TextStyle(color: Colors.white70)),
              Text("Address: $borrowerAddress",
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              Text(
                'Referred By: ${referrer != null ? (referrer['first_name'] ?? referrer['username'] ?? 'Unknown') : 'Direct Application'}',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              const Text("Uploaded Documents",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              documents.isEmpty
                  ? const Text("No documents uploaded",
                      style: TextStyle(color: Colors.grey))
                  : Column(
                      children: documents.map((doc) {
                        final fileName = doc['file_name'] ?? 'Unknown';
                        return ListTile(
                          leading: const Icon(Icons.insert_drive_file,
                              color: Colors.white),
                          title: Text(fileName,
                              style: const TextStyle(color: Colors.white)),
                        );
                      }).toList(),
                    ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close", style: TextStyle(color: Colors.blue)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () =>
                updateLoanStatus(loan['id'].toString(), 'approved'),
            child: const Text("Accept"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () =>
                updateLoanStatus(loan['id'].toString(), 'rejected'),
            child: const Text("Reject"),
          ),
        ],
      ),
    );
  }

  Widget buildDataTable() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width),
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(Colors.grey[900]),
          dataRowColor: MaterialStateProperty.all(Colors.grey[850]),
          headingTextStyle:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          dataTextStyle: const TextStyle(color: Colors.white70),
          columns: const [
            DataColumn(label: Text('Borrower Name')),
            DataColumn(label: Text('Address')),
            DataColumn(label: Text('Amount')),
            DataColumn(label: Text('Purpose')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Referrer')),
            DataColumn(label: Text('Actions')),
          ],
          rows: loans.map((loan) {
            final referrer = loan['referrer'];

            final name =
                "${loan['first_name'] ?? ''} ${loan['last_name'] ?? ''}".trim();
            final address = loan['address'] ?? '-';
            final amount = (loan['loan_amount'] ?? 0).toDouble();
            final status = loan['status'] ?? 'pending';
            final referrerName =
                referrer != null ? (referrer['first_name'] ?? referrer['username']) : 'Direct Application';

            return DataRow(cells: [
              DataCell(Text(name.isNotEmpty ? name : 'N/A')),
              DataCell(Text(address)),
              DataCell(Text('₹${amount.toStringAsFixed(2)}')),
              DataCell(Text(loan['loan_purpose'] ?? '-')),
              DataCell(Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getStatusColor(status).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: TextStyle(color: _getStatusColor(status)),
                ),
              )),
              DataCell(Text(referrerName ?? 'Direct Application')),
              DataCell(ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                onPressed: () => showLoanDetails(loan),
                child: const Text("View"),
              )),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminDashboardScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                const Text(
                  'Pending Loans',
                  style: TextStyle(
                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : loans.isEmpty
                      ? const Center(
                          child: Text(
                            'No pending loans',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: buildDataTable(),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
