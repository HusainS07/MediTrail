import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:meditrial/core/theme/app_theme.dart';
import 'package:meditrial/features/records/application/supabase_medical_vault_service.dart';
import 'package:meditrial/features/profile/application/profile_controller.dart';
import 'package:meditrial/models/medical_document.dart';
import 'package:meditrial/models/medical_profile.dart';
import 'package:uuid/uuid.dart';

class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});

  @override
  RecordsScreenState createState() => RecordsScreenState();
}

class RecordsScreenState extends ConsumerState<RecordsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> openUploadSheet() => _showUploadSheet();

  Future<void> openDoctorShareFlow() async {
    final profile = ref.read(currentProfileProvider).asData?.value;
    final vault = ref.read(supabaseMedicalVaultServiceProvider);
    if (profile == null) {
      _showMessage('Create a profile before sharing medical documents.');
      return;
    }
    if (vault == null) {
      _showMessage('Configure the private cloud vault before sharing files.');
      return;
    }

    try {
      final documents = await vault.listDocuments(
        ownerUserId: profile.ownerUserId,
        profileId: profile.id,
      );
      if (!mounted) {
        return;
      }
      if (documents.isEmpty) {
        _showMessage('Upload a medical document before sharing with a doctor.');
        return;
      }

      final document = await showModalBottomSheet<MedicalDocument>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(
                title: Text('Choose a document to share'),
                subtitle: Text('Only the selected document will be shared.'),
              ),
              ...documents.map(
                (document) => ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(document.title),
                  subtitle: Text(
                    '${document.category} · ${document.originalFileName}',
                  ),
                  onTap: () => Navigator.pop(context, document),
                ),
              ),
            ],
          ),
        ),
      );
      if (document == null || !mounted) {
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Create a doctor sharing link?'),
          content: const Text(
            'Anyone with the link can view this document for 15 minutes. '
            'Share it only with the intended doctor.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Create link'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        return;
      }

      final link = await vault.createDocumentShareLink(
        ownerUserId: profile.ownerUserId,
        document: document,
      );
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Temporary sharing link'),
          content: SelectableText(link),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: link));
                if (context.mounted) {
                  Navigator.pop(context);
                  _showMessage('Temporary sharing link copied.');
                }
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy link'),
            ),
          ],
        ),
      );
    } catch (error) {
      _showMessage('Could not create a sharing link: $error');
    }
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _showUploadSheet() async {
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a profile before uploading documents.'),
        ),
      );
      return;
    }
    if (ref.read(supabaseMedicalVaultServiceProvider) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Configure Supabase cloud storage before adding files.',
          ),
        ),
      );
      return;
    }

    final titleController = TextEditingController();
    final categoryController = ValueNotifier<String>(
      MedicalDocument.prescription,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Upload medical document',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Document title',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: categoryController.value,
                    items: const [
                      DropdownMenuItem(
                        value: MedicalDocument.prescription,
                        child: Text('Prescription'),
                      ),
                      DropdownMenuItem(
                        value: MedicalDocument.bloodReport,
                        child: Text('Blood Report'),
                      ),
                      DropdownMenuItem(
                        value: MedicalDocument.labReport,
                        child: Text('Laboratory Report'),
                      ),
                      DropdownMenuItem(
                        value: MedicalDocument.radiology,
                        child: Text('Radiology and Scans'),
                      ),
                      DropdownMenuItem(
                        value: MedicalDocument.dischargeSummary,
                        child: Text('Discharge Summary'),
                      ),
                      DropdownMenuItem(
                        value: MedicalDocument.other,
                        child: Text('Other'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        categoryController.value = value;
                        setState(() {});
                      }
                    },
                    decoration: const InputDecoration(labelText: 'Category'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            Navigator.of(context).pop();
                            await _uploadSelectedFile(
                              profile: profile,
                              category: categoryController.value,
                              title: titleController.text,
                              fromImagePicker: false,
                            );
                          },
                          icon: const Icon(Icons.upload_file_rounded),
                          label: const Text('Choose PDF'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.of(context).pop();
                            await _uploadSelectedFile(
                              profile: profile,
                              category: categoryController.value,
                              title: titleController.text,
                              fromImagePicker: true,
                            );
                          },
                          icon: const Icon(Icons.image_rounded),
                          label: const Text('Choose image'),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _uploadSelectedFile({
    required MedicalProfile profile,
    required String category,
    required String title,
    required bool fromImagePicker,
  }) async {
    try {
      final vault = ref.read(supabaseMedicalVaultServiceProvider);
      if (vault == null) {
        throw StateError('Supabase cloud storage is not configured.');
      }

      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: fromImagePicker
            ? ['png', 'jpg', 'jpeg', 'webp']
            : ['pdf'],
      );
      if (result.isEmpty) {
        return;
      }

      final pickedFile = result.single;
      final filePath = pickedFile.path;
      if (filePath == null || filePath.isEmpty) {
        throw StateError('Could not resolve the selected file path.');
      }

      final extension = pickedFile.extension?.toLowerCase();
      if (fromImagePicker &&
          !const {'png', 'jpg', 'jpeg', 'webp'}.contains(extension)) {
        throw StateError('Choose a PNG, JPEG, or WEBP image.');
      }
      final mimeType = fromImagePicker
          ? 'image/${extension == 'jpg' ? 'jpeg' : extension}'
          : 'application/pdf';
      final documentId = const Uuid().v4();
      final document = MedicalDocument(
        id: documentId,
        profileId: profile.id,
        title: title.trim().isEmpty
            ? (fromImagePicker ? 'Uploaded image' : 'PDF report')
            : title.trim(),
        category: category,
        originalFileName: pickedFile.name,
        storagePath: '$documentId.enc',
        mimeType: mimeType,
        fileSizeBytes: await File(filePath).length(),
        uploadedAt: DateTime.now(),
      );

      await vault.saveDocument(
        ownerUserId: profile.ownerUserId,
        document: document,
        sourcePath: filePath,
      );

      if (mounted) {
        ref.invalidate(medicalDocumentsProvider(profile.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document uploaded to your private cloud vault.'),
          ),
        );
        setState(() {});
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Upload failed: $error')));
      }
    }
  }

  Future<void> _deleteDocument({
    required String ownerUserId,
    required String profileId,
    required String documentId,
  }) async {
    try {
      final vault = ref.read(supabaseMedicalVaultServiceProvider);
      if (vault == null) {
        throw StateError('Supabase cloud storage is not configured.');
      }
      await vault.deleteDocument(
        ownerUserId: ownerUserId,
        profileId: profileId,
        documentId: documentId,
      );
      if (mounted) {
        ref.invalidate(medicalDocumentsProvider(profileId));
        setState(() {});
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Delete failed: $error')));
      }
    }
  }

  Future<void> _downloadDocument({
    required String ownerUserId,
    required MedicalDocument document,
  }) async {
    try {
      final vault = ref.read(supabaseMedicalVaultServiceProvider);
      if (vault == null) {
        throw StateError('Supabase cloud storage is not configured.');
      }
      final bytes = await vault.downloadDocument(
        ownerUserId: ownerUserId,
        document: document,
      );
      final savedFile = await FilePicker.saveFile(
        fileName: document.originalFileName,
        bytes: Uint8List.fromList(bytes),
        mimeType: document.mimeType,
        dialogTitle: 'Save medical document',
      );
      if (savedFile != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document downloaded successfully.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Download failed: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.asData?.value;
    final vault = ref.watch(supabaseMedicalVaultServiceProvider);
    final documentsAsync = profile == null
        ? null
        : ref.watch(medicalDocumentsProvider(profile.id));

    return Scaffold(
      appBar: AppBar(title: const Text('My Records')),
      body: profile == null
          ? const Center(
              child: Text(
                'Complete profile setup to unlock the medical vault.',
              ),
            )
          : vault == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Cloud vault is not configured yet. Add your Supabase project URL and publishable key to enable file storage.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : documentsAsync!.when(
              error: (error, _) => Center(
                child: Text('Could not load your cloud vault: $error'),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              data: (documents) {
                final filtered = documents.where((doc) {
                  final query = _searchController.text.trim().toLowerCase();
                  if (query.isEmpty) {
                    return true;
                  }
                  return doc.title.toLowerCase().contains(query) ||
                      doc.category.toLowerCase().contains(query) ||
                      doc.originalFileName.toLowerCase().contains(query);
                }).toList();

                return SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Search records',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Medical Vault',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Files are stored in your private cloud vault and can be downloaded on this device.',
                          style: TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: filtered.isEmpty
                              ? const Center(
                                  child: Text(
                                    'No documents in your cloud vault yet. Add one to begin.',
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: filtered.length,
                                  itemBuilder: (context, index) {
                                    final document = filtered[index];
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      child: ListTile(
                                        leading: Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE0F2FE),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Icon(
                                            document.mimeType.contains('pdf')
                                                ? Icons.picture_as_pdf_rounded
                                                : Icons
                                                      .insert_drive_file_rounded,
                                            color: AppTheme.primaryNavy,
                                          ),
                                        ),
                                        title: Text(
                                          document.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Text(
                                          '${document.category} • ${document.originalFileName}',
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip: 'Download',
                                              icon: const Icon(
                                                Icons.download_rounded,
                                              ),
                                              onPressed: () =>
                                                  _downloadDocument(
                                                    ownerUserId:
                                                        profile.ownerUserId,
                                                    document: document,
                                                  ),
                                            ),
                                            IconButton(
                                              tooltip: 'Delete',
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                              ),
                                              onPressed: () => _deleteDocument(
                                                ownerUserId:
                                                    profile.ownerUserId,
                                                profileId: profile.id,
                                                documentId: document.id,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: vault == null ? null : _showUploadSheet,
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Upload'),
      ),
    );
  }
}
