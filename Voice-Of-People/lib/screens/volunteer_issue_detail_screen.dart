import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import '../models/issue_model.dart';
import '../services/firestore_service.dart';

class VolunteerIssueDetailScreen extends StatefulWidget {
  final IssueModel issue;

  const VolunteerIssueDetailScreen({super.key, required this.issue});

  @override
  State<VolunteerIssueDetailScreen> createState() => _VolunteerIssueDetailScreenState();
}

class _VolunteerIssueDetailScreenState extends State<VolunteerIssueDetailScreen> {
  final _noteController = TextEditingController();
  final List<XFile> _verificationMedia = [];
  VerificationResult _selectedResult = VerificationResult.verified;
  bool _isProcessing = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _acceptIssue() async {
    setState(() => _isProcessing = true);

    try {
      await FirestoreService.acceptIssue(widget.issue.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Issue accepted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _showError('Failed to accept issue: $e');
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _navigateToLocation() async {
    final latitude = widget.issue.latitude;
    final longitude = widget.issue.longitude;

    // Try Google Maps first, then fallback to other map apps
    final googleMapsUrl = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude');
    final appleMapsUrl = Uri.parse('https://maps.apple.com/?daddr=$latitude,$longitude');

    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(appleMapsUrl)) {
        await launchUrl(appleMapsUrl, mode: LaunchMode.externalApplication);
      } else {
        _showError('No map application found');
      }
    } catch (e) {
      _showError('Failed to open maps: $e');
    }
  }

  Future<void> _pickVerificationMedia() async {
    try {
      final ImagePicker picker = ImagePicker();

      final source = await showDialog<ImageSource>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Select Source'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      );

      if (source != null) {
        final XFile? file = await picker.pickImage(source: source);
        if (file != null) {
          setState(() {
            _verificationMedia.add(file);
          });
        }
      }
    } catch (e) {
      _showError('Failed to pick media: $e');
    }
  }

  Future<List<String>> _uploadVerificationMedia() async {
    final urls = <String>[];

    for (final media in _verificationMedia) {
      try {
        final file = File(media.path);
        final fileName = 'verifications/${DateTime.now().millisecondsSinceEpoch}_${media.name}';
        final ref = FirebaseStorage.instance.ref().child(fileName);

        await ref.putFile(file);
        final url = await ref.getDownloadURL();
        urls.add(url);
      } catch (e) {
        print('Failed to upload ${media.name}: $e');
      }
    }

    return urls;
  }

  Future<void> _submitVerification() async {
    if (_noteController.text.trim().isEmpty) {
      _showError('Please enter verification notes');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // Upload verification media
      final mediaUrls = await _uploadVerificationMedia();

      // Update verification
      await FirestoreService.updateVerification(
        issueId: widget.issue.id,
        result: _selectedResult,
        note: _noteController.text.trim(),
        mediaUrls: mediaUrls.isNotEmpty ? mediaUrls : null,
      );

      // If verified, mark as resolved
      if (_selectedResult == VerificationResult.verified) {
        await FirestoreService.resolveIssue(widget.issue.id);
      } else {
        // If not observed, update status to acknowledged
        await FirestoreService.updateIssue(
          widget.issue.id,
          {'status': IssueStatus.acknowledged.name},
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verification submitted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _showError('Failed to submit verification: $e');
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAssigned = widget.issue.status == IssueStatus.assigned;
    final isInProgress = widget.issue.status == IssueStatus.inProgress;
    final isCompleted = widget.issue.status == IssueStatus.resolved ||
        widget.issue.status == IssueStatus.acknowledged;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Issue Details'),
        actions: [
          if (isInProgress || isAssigned)
            IconButton(
              icon: const Icon(Icons.navigation),
              onPressed: _navigateToLocation,
              tooltip: 'Navigate',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Issue Details
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.issue.title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Chip(
                      label: Text(IssueModel.getCategoryDisplayName(widget.issue.category)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Description',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(widget.issue.description),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Candidate Info
            Card(
              child: ListTile(
                leading: const Icon(Icons.person),
                title: Text('Reported by: ${widget.issue.candidateName}'),
                subtitle: Text(widget.issue.candidatePhone),
              ),
            ),
            const SizedBox(height: 16),
            // Location
            Card(
              child: ListTile(
                leading: const Icon(Icons.location_on),
                title: const Text('Location'),
                subtitle: Text(widget.issue.address),
                trailing: IconButton(
                  icon: const Icon(Icons.directions),
                  onPressed: _navigateToLocation,
                ),
              ),
            ),
            // Attached Media
            if (widget.issue.mediaUrls.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Attached Media',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.issue.mediaUrls.length,
                  itemBuilder: (context, index) {
                    return Container(
                      width: 200,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        image: DecorationImage(
                          image: NetworkImage(widget.issue.mediaUrls[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            // Accept/Decline buttons for assigned issues
            if (isAssigned) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _acceptIssue,
                      icon: const Icon(Icons.check),
                      label: const Text('Accept'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isProcessing ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      label: const Text('Decline'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            // Verification form for in-progress issues
            if (isInProgress) ...[
              const SizedBox(height: 24),
              Text(
                'Submit Verification',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              // Observation Result
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Observation Result',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    RadioListTile<VerificationResult>(
                      title: const Text('Issue Confirmed'),
                      subtitle: const Text('The reported issue was observed'),
                      value: VerificationResult.verified,
                      groupValue: _selectedResult,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedResult = value);
                        }
                      },
                    ),
                    RadioListTile<VerificationResult>(
                      title: const Text('Issue Not Observed'),
                      subtitle: const Text('The issue was not found during inspection'),
                      value: VerificationResult.notObserved,
                      groupValue: _selectedResult,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedResult = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Verification Notes
              TextField(
                controller: _noteController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Verification Notes',
                  hintText: 'Enter factual observations about the issue',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              // Verification Media
              const Text(
                'Verification Photos',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (_verificationMedia.isNotEmpty)
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _verificationMedia.length,
                    itemBuilder: (context, index) {
                      return Stack(
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              image: DecorationImage(
                                image: FileImage(File(_verificationMedia[index].path)),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 12,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _verificationMedia.removeAt(index);
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _verificationMedia.length < 5 ? _pickVerificationMedia : null,
                icon: const Icon(Icons.add_photo_alternate),
                label: Text(_verificationMedia.isEmpty
                    ? 'Add Verification Photos'
                    : 'Add More (${_verificationMedia.length}/5)'),
              ),
              const SizedBox(height: 24),
              // Submit Button
              ElevatedButton(
                onPressed: _isProcessing ? null : _submitVerification,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Submit Verification',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
            // Show verification results if completed
            if (isCompleted && widget.issue.verificationResult != VerificationResult.pending) ...[
              const SizedBox(height: 24),
              Card(
                color: widget.issue.verificationResult == VerificationResult.verified
                    ? Colors.green.shade50
                    : Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verification Result',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            widget.issue.verificationResult == VerificationResult.verified
                                ? Icons.check_circle
                                : Icons.info,
                            color: widget.issue.verificationResult == VerificationResult.verified
                                ? Colors.green
                                : Colors.orange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.issue.verificationResult == VerificationResult.verified
                                  ? 'Issue Confirmed'
                                  : 'Issue Not Observed',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      if (widget.issue.verificationNote != null) ...[
                        const SizedBox(height: 8),
                        Text('Notes: ${widget.issue.verificationNote}'),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
