import 'package:flutter/material.dart';

class LoanDetailsPage extends StatelessWidget {
  final Map<String, dynamic> loanData;

  const LoanDetailsPage({super.key, required this.loanData});

  @override
  Widget build(BuildContext context) {
    // Borrower data (joined as user_profiles)
    final borrower = loanData['user_profiles'];
    // Merchant data (joined as referred_by -> user_profiles)
    final merchant = loanData['referred_by']?['user_profiles'];

    final amount = loanData['loan_amount'];
    final purpose = loanData['loan_purpose'];
    final status = loanData['status'];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Loan Details'),
        backgroundColor: Colors.grey[900],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text(
              'Borrower Name: ${borrower?['username'] ?? '-'}',
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              'Borrower Address: ${borrower?['address'] ?? '-'}',
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              'Borrower Age: ${borrower?['age']?.toString() ?? '-'}',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              'Amount: ₹${amount != null ? amount.toStringAsFixed(2) : '-'}',
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              'Purpose: ${purpose ?? '-'}',
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              'Status: ${status ?? '-'}',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              'Referred By: ${merchant?['username'] ?? 'Direct Application'}',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}




