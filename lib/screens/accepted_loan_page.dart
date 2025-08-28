import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AcceptedLoansPage extends StatefulWidget {
  const AcceptedLoansPage({super.key});

  @override
  State<AcceptedLoansPage> createState() => _AcceptedLoansPageState();
}

class _AcceptedLoansPageState extends State<AcceptedLoansPage> {
  final supabase = Supabase.instance.client;

  List<dynamic> loans = [];
  List<String> purposes = ["All"];
  bool isLoading = true;
  String? selectedPurpose = 'All';

  @override
  void initState() {
    super.initState();
    fetchPurposes();
    fetchAcceptedLoans();
  }

  Future<void> fetchPurposes() async {
    try {
      final response = await supabase
          .from('loans')
          .select('loan_purpose')
          .neq('loan_purpose', '')
          .order('loan_purpose', ascending: true);

      final uniquePurposes =
          (response as List).map((e) => e['loan_purpose'] as String).toSet().toList();

      setState(() {
        purposes = ["All", ...uniquePurposes];
      });
    } catch (e) {
      debugPrint('Error fetching purposes: $e');
    }
  }

  Future<void> fetchAcceptedLoans() async {
    setState(() => isLoading = true);

    try {
      var query = supabase.from('loans').select('''
        id,
        loan_amount,
        loan_purpose,
        status,
        created_at,
        borrower:user_profiles!loans_user_id_fkey (
          username,
          phone,
          address,
          email
        ),
        merchant:user_profiles!loans_referred_by_fkey (
          username
        )
      ''').eq('status', 'approved');

      if (selectedPurpose != null && selectedPurpose != 'All') {
        query = query.eq('loan_purpose', selectedPurpose!);
      }

      final response = await query.order('created_at', ascending: false);

      setState(() {
        loans = (response is List) ? response : [];
      });
    } catch (e) {
      debugPrint('Error fetching accepted loans: $e');
      setState(() => loans = []);
    } finally {
      setState(() => isLoading = false);
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.amber;
      case 'approved':
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void showLoanDetails(Map<String, dynamic> loan) {
    final borrower = loan['borrower'] ?? {};
    final merchant = loan['merchant'] ?? {};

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
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              const Text("Borrower Info",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text("Username: ${borrower['username'] ?? '-'}",
                  style: const TextStyle(color: Colors.white70)),
              Text("Phone: ${borrower['phone'] ?? '-'}",
                  style: const TextStyle(color: Colors.white70)),
              Text("Email: ${borrower['email'] ?? '-'}",
                  style: const TextStyle(color: Colors.white70)),
              Text("Address: ${borrower['address'] ?? '-'}",
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              Text(
                'Referred By: ${merchant['username'] ?? 'Direct Application'}',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close", style: TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Accepted Loans',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Purpose filter dropdown
              DropdownButtonFormField<String>(
                value: selectedPurpose,
                dropdownColor: Colors.grey[900],
                decoration: InputDecoration(
                  labelText: "Filter by Purpose",
                  labelStyle: const TextStyle(color: Colors.white70),
                  filled: true,
                  fillColor: Colors.grey[850],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                style: const TextStyle(color: Colors.white),
                items: purposes
                    .map((purpose) => DropdownMenuItem(
                          value: purpose,
                          child: Text(purpose),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    selectedPurpose = value;
                  });
                  fetchAcceptedLoans();
                },
              ),

              const SizedBox(height: 16),

              // Loan DataTable - FULL SCREEN
              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : loans.isEmpty
                        ? const Center(
                            child: Text(
                              "No accepted loans found",
                              style: TextStyle(color: Colors.white70),
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minWidth: constraints.maxWidth,
                                  ),
                                  child: SingleChildScrollView(
                                    child: DataTable(
                                      headingRowColor:
                                          MaterialStateProperty.all(
                                              Colors.grey[900]),
                                      dataRowColor: MaterialStateProperty.all(
                                          Colors.grey[850]),
                                      columnSpacing: 24,
                                      columns: const [
                                        DataColumn(
                                            label: Text('Borrower Name',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold))),
                                        DataColumn(
                                            label: Text('Address',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold))),
                                        DataColumn(
                                            label: Text('Amount',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold))),
                                        DataColumn(
                                            label: Text('Purpose',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold))),
                                        DataColumn(
                                            label: Text('Status',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold))),
                                        DataColumn(
                                            label: Text('Referrer',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold))),
                                        DataColumn(
                                            label: Text('Actions',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold))),
                                      ],
                                      rows: loans.map((loan) {
                                        final borrower = loan['borrower'] ?? {};
                                        final merchant = loan['merchant'] ?? {};
                                        final status = loan['status'] ?? '';

                                        return DataRow(cells: [
                                          DataCell(Text(
                                              borrower['username'] ?? '-',
                                              style: const TextStyle(
                                                  color: Colors.white))),
                                          DataCell(Text(
                                              borrower['address'] ?? '-',
                                              style: const TextStyle(
                                                  color: Colors.white))),
                                          DataCell(Text(
                                              '₹${loan['loan_amount'] ?? 0}',
                                              style: const TextStyle(
                                                  color: Colors.white))),
                                          DataCell(Text(
                                              loan['loan_purpose'] ?? '-',
                                              style: const TextStyle(
                                                  color: Colors.white))),
                                          DataCell(Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: getStatusColor(status),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              status.toLowerCase(),
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          )),
                                          DataCell(Text(
                                              merchant['username'] ?? 'Direct Application',
                                              style: const TextStyle(
                                                  color: Colors.white70))),
                                          DataCell(ElevatedButton(
                                            onPressed: () => showLoanDetails(loan),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.blue,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                            ),
                                            child: const Text("View"),
                                          )),
                                        ]);
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}