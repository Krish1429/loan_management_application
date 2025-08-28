import 'package:flutter/material.dart';
import '../supabase_client.dart';
import 'upload_documents_page.dart'; // ✅ Ensure this file exists

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> notifications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchNotifications();
    markAllAsRead(); // ✅ Mark all as read when opening screen
  }

  /// Fetch notifications for current user
  Future<void> fetchNotifications() async {
    final userId = supabase.auth.currentUser!.id;

    final response = await supabase
        .from('notifications')
        .select('id, user_id, message, type, loan_id, is_read, created_at')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    setState(() {
      notifications = List<Map<String, dynamic>>.from(response);
      isLoading = false;
    });
  }

  /// Mark all user's unread notifications as read
  Future<void> markAllAsRead() async {
    final userId = supabase.auth.currentUser!.id;

    await supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId) // ✅ Fix: match user_id not id
        .eq('is_read', false);
  }

  /// Handle notification tap → check loan status → navigate if approved
  void handleNotificationTap(Map<String, dynamic> notification) async {
    debugPrint("📩 Tapped Notification: $notification");

    final loanId = notification['loan_id'];
    final type = notification['type'];

    if (type != 'loan' || loanId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No Loan ID found for this notification')),
      );
      return;
    }

    try {
      final loan = await supabase
          .from('loans')
          .select('id, status') // ✅ Fetch loan id + status
          .eq('id', loanId)
          .maybeSingle();

      if (loan == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Loan not found')),
        );
        return;
      }

      if (loan['status'] == 'approved') {
        // ✅ Navigate to UploadDocumentsPage if approved
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UploadDocumentsPage(loanId: loan['id'].toString()),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'This loan is currently "${loan['status']}". Upload not allowed.',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error checking loan status: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error checking loan status')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? const Center(child: Text('No notifications yet'))
              : ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final n = notifications[index];
                    return GestureDetector(
                      onTap: () => handleNotificationTap(n),
                      child: Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListTile(
                          leading: Icon(
                            n['is_read'] == true
                                ? Icons.notifications_none
                                : Icons.notifications_active,
                            color: n['is_read'] == true
                                ? Colors.grey
                                : Colors.blue,
                          ),
                          title: Text(n['message'] ?? ''),
                          subtitle: Text('Type: ${n['type'] ?? ''}'),
                          trailing: Text(
                            n['created_at']?.toString().substring(0, 10) ?? '',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
