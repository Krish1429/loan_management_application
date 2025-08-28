import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class UploadDocumentsPage extends StatefulWidget {
  final String loanId;

  const UploadDocumentsPage({super.key, required this.loanId});

  @override
  State<UploadDocumentsPage> createState() => _UploadDocumentsPageState();
}

class _UploadDocumentsPageState extends State<UploadDocumentsPage> {
  final List<String> requiredDocs = [
    "Aadhaar front image",
    "Aadhaar back image",
    "Salary Slip",
    "PAN front",
    "Bank statement",
    "Invoice",
    "Appraisal Slip",
    "Address Proof",
    "EB/Gas/Tax Bill",
    "Gold Product Live Photo",
  ];

  final Map<String, PlatformFile?> selectedFiles = {};
  List<Map<String, dynamic>> uploadedDocs = [];
  bool isApproved = false;
  bool isLoading = true;

  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    checkLoanStatus();
  }

  /// ✅ Check loan status & fetch already uploaded docs
  Future<void> checkLoanStatus() async {
    try {
      final loan = await supabase
          .from('loans')
          .select('status')
          .eq('id', widget.loanId)
          .maybeSingle();

      final docs = await supabase
          .from('merchant_documents')
          .select()
          .eq('loan_id', widget.loanId);

      setState(() {
        isApproved = loan != null && loan['status'] == 'approved';
        uploadedDocs = List<Map<String, dynamic>>.from(docs);
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error checking loan status: $e')),
        );
      }
    }
  }

  /// ✅ File Picker for each document
  Future<void> pickFile(String docType) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result != null && result.files.isNotEmpty) {
      setState(() => selectedFiles[docType] = result.files.first);
    }
  }

  /// ✅ Upload all selected documents to Supabase storage & DB
  Future<void> uploadAll() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User not logged in")),
        );
      }
      return;
    }

    const bucket = 'documents'; // ✅ Ensure this bucket exists

    try {
      for (final entry in selectedFiles.entries) {
        final docType = entry.key;
        final file = entry.value;
        if (file == null) continue;

        final filePath =
            'merchant_uploads/${user.id}/${widget.loanId}_${DateTime.now().millisecondsSinceEpoch}_${file.name}';

        // ✅ Upload as bytes
        final fileBytes = File(file.path!).readAsBytesSync();

        await supabase.storage.from(bucket).uploadBinary(
              filePath,
              fileBytes,
              fileOptions: const FileOptions(upsert: true),
            );

        // ✅ Get public URL
        final publicUrl = supabase.storage.from(bucket).getPublicUrl(filePath);

        // ✅ Save metadata in DB
        await supabase.from('merchant_documents').insert({
          'loan_id': widget.loanId,
          'merchant_id': user.id,
          'document_type': docType,
          'file_url': publicUrl,
          'uploaded_at': DateTime.now().toIso8601String(),
        });
      }

      // ✅ Optional: notify admin
      await supabase.from('notifications').insert({
        'user_id': user.id,
        'loan_id': widget.loanId,
        'message': 'Merchant uploaded documents for loan ${widget.loanId}',
        'type': 'document_upload',
        'status': 'unread',
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Documents uploaded successfully ✅')),
      );

      // Refresh uploaded docs
      await checkLoanStatus();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading documents: $e')),
      );
    }
  }

  /// ✅ Open file URL in browser
  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open file URL')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A171E),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!isApproved) {
      return Scaffold(
        backgroundColor: const Color(0xFF1A171E),
        appBar: AppBar(title: const Text('Upload Documents')),
        body: const Center(
          child: Text(
            'Loan is not approved.\nYou cannot upload documents.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Documents'),
        backgroundColor: Colors.black,
      ),
      backgroundColor: const Color(0xFF1A171E),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (uploadedDocs.isNotEmpty) ...[
            const Text("Already Uploaded Documents",
                style: TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 10),
            for (final doc in uploadedDocs)
              Card(
                color: Colors.grey[900],
                child: ListTile(
                  leading: const Icon(Icons.insert_drive_file,
                      color: Colors.deepPurpleAccent),
                  title: Text(doc['document_type'],
                      style: const TextStyle(color: Colors.white)),
                  subtitle: Text(
                    doc['file_url'],
                    style: const TextStyle(color: Colors.greenAccent),
                  ),
                  onTap: () => _openUrl(doc['file_url']),
                ),
              ),
            const SizedBox(height: 20),
          ],
          const Text("Pending Documents",
              style: TextStyle(color: Colors.white, fontSize: 18)),
          const SizedBox(height: 10),
          for (final doc in requiredDocs)
            if (!uploadedDocs
                .any((uploaded) => uploaded['document_type'] == doc))
              Card(
                color: Colors.grey[900],
                child: ListTile(
                  title: Text(doc, style: const TextStyle(color: Colors.white)),
                  subtitle: selectedFiles[doc] != null
                      ? Text(
                          selectedFiles[doc]!.name,
                          style: const TextStyle(color: Colors.greenAccent),
                        )
                      : const Text(
                          "No file selected",
                          style: TextStyle(color: Colors.white70),
                        ),
                  trailing: IconButton(
                    icon: const Icon(Icons.upload_file,
                        color: Colors.deepPurpleAccent),
                    onPressed: () => pickFile(doc),
                  ),
                ),
              ),
          const SizedBox(height: 20),
          if (selectedFiles.isNotEmpty)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: uploadAll,
              child: const Text("Submit Documents"),
            ),
        ],
      ),
    );
  }
}


