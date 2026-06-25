import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/issue_model.dart';

class IssueDetailScreen extends StatelessWidget {
  final String issueId;

  const IssueDetailScreen({super.key, required this.issueId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Issue Details'),
      ),
      body: FutureBuilder<IssueModel?>(
        future: FirestoreService.getIssue(issueId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final issue = snapshot.data;

          if (issue == null) {
            return const Center(child: Text('Issue not found'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Badge
                _StatusBadge(status: issue.status),
                const SizedBox(height: 16),
                // Title
                Text(
                  issue.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                // Category and Date
                Row(
                  children: [
                    Chip(
                      label: Text(IssueModel.getCategoryDisplayName(issue.category)),
                      avatar: Icon(_getCategoryIcon(issue.category), size: 18),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatDate(issue.createdAt),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Description
                _SectionTitle(title: 'Description'),
                const SizedBox(height: 8),
                Text(issue.description),
                const SizedBox(height: 16),
                // Location
                _SectionTitle(title: 'Location'),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_on),
                    title: Text(issue.address),
                    subtitle: Text(
                      'Lat: ${issue.latitude.toStringAsFixed(6)}, Lng: ${issue.longitude.toStringAsFixed(6)}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                // Media
                if (issue.mediaUrls.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Attached Media'),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: issue.mediaUrls.length,
                      itemBuilder: (context, index) {
                        return Container(
                          width: 200,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(
                              image: NetworkImage(issue.mediaUrls[index]),
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                // Volunteer Info
                if (issue.assignedVolunteerName != null) ...[
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Assigned Volunteer'),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.person),
                      title: Text(issue.assignedVolunteerName!),
                      subtitle: issue.assignedVolunteerId != null
                          ? Text('ID: ${issue.assignedVolunteerId}')
                          : null,
                    ),
                  ),
                ],
                // Verification Results
                if (issue.verificationResult != VerificationResult.pending) ...[
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Verification Result'),
                  const SizedBox(height: 8),
                  Card(
                    color: issue.verificationResult == VerificationResult.verified
                        ? Colors.green.shade50
                        : Colors.orange.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                issue.verificationResult == VerificationResult.verified
                                    ? Icons.check_circle
                                    : Icons.info,
                                color: issue.verificationResult == VerificationResult.verified
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  issue.verificationResult == VerificationResult.verified
                                      ? 'Verified – Issue confirmed'
                                      : 'Verified – Issue not observed during inspection',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          if (issue.verificationNote != null) ...[
                            const SizedBox(height: 8),
                            Text('Note: ${issue.verificationNote}'),
                          ],
                          if (issue.verifiedAt != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Verified on: ${_formatDate(issue.verifiedAt!)}',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                // Verification Media
                if (issue.verificationMediaUrls != null && issue.verificationMediaUrls!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Verification Photos'),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: issue.verificationMediaUrls!.length,
                      itemBuilder: (context, index) {
                        return Container(
                          width: 200,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(
                              image: NetworkImage(issue.verificationMediaUrls![index]),
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  IconData _getCategoryIcon(IssueCategory category) {
    switch (category) {
      case IssueCategory.infrastructure:
        return Icons.construction;
      case IssueCategory.water:
        return Icons.water_drop;
      case IssueCategory.electricity:
        return Icons.electrical_services;
      case IssueCategory.sanitation:
        return Icons.cleaning_services;
      case IssueCategory.safety:
        return Icons.security;
      case IssueCategory.health:
        return Icons.local_hospital;
      case IssueCategory.education:
        return Icons.school;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final IssueStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;

    switch (status) {
      case IssueStatus.submitted:
        color = Colors.blue;
        icon = Icons.send;
        break;
      case IssueStatus.underReview:
        color = Colors.orange;
        icon = Icons.pending;
        break;
      case IssueStatus.assigned:
        color = Colors.purple;
        icon = Icons.assignment_ind;
        break;
      case IssueStatus.inProgress:
        color = Colors.amber;
        icon = Icons.construction;
        break;
      case IssueStatus.resolved:
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case IssueStatus.acknowledged:
        color = Colors.teal;
        icon = Icons.info;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Text(
            IssueModel.getStatusDisplayName(status),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
