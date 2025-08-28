import 'package:flutter/material.dart';

class LoanDetailsWidget extends StatelessWidget {
  final Map<String, dynamic> loan;
  final bool showActions;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  const LoanDetailsWidget({
    super.key,
    required this.loan,
    this.showActions = false,
    this.onApprove,
    this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              "Loan Details",
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),

            // Borrower Info
            _buildDetailRow("Borrower", loan['borrower']?['username'] ?? "N/A"),
            _buildDetailRow("Phone", loan['borrower']?['phone'] ?? "N/A"),
            _buildDetailRow("Email", loan['borrower']?['email'] ?? "N/A"),
            _buildDetailRow("Address", loan['borrower']?['address'] ?? "N/A"),

            const Divider(),

            // Loan Info
            _buildDetailRow("Loan Amount", "₹${loan['loan_amount']}"),
            _buildDetailRow("Purpose", loan['purpose'] ?? "N/A"),
            _buildDetailRow("Status", loan['status'] ?? "N/A"),
            _buildDetailRow("Created At", loan['created_at'] ?? "N/A"),

            const Divider(),

            // Merchant Info (if available)
            if (loan['merchant'] != null)
              _buildDetailRow("Referred By", loan['merchant']?['username'] ?? "N/A"),

            const SizedBox(height: 20),

            // Actions only for Pending Loans Page
            if (showActions)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onApprove,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      child: const Text("Approve"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onReject,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: const Text("Reject"),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$label: ",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}
