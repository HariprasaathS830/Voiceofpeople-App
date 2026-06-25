import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/civic_auth_service.dart';
import '../services/firestore_service.dart';
import '../models/issue_model.dart';
import 'report_issue_screen.dart';
import 'issue_detail_screen.dart';

class NewCandidateDashboard extends StatefulWidget {
  const NewCandidateDashboard({super.key});

  @override
  State<NewCandidateDashboard> createState() => _NewCandidateDashboardState();
}

class _NewCandidateDashboardState extends State<NewCandidateDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTabIndex = 0;

  final List<IssueStatus> _statusTabs = [
    IssueStatus.submitted,
    IssueStatus.underReview,
    IssueStatus.assigned,
    IssueStatus.inProgress,
    IssueStatus.resolved,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statusTabs.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _selectedTabIndex = _tabController.index;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<CivicAuthService>(context);
    final candidateId = authService.currentCandidate?.id;

    if (candidateId == null) {
      return const Scaffold(
        body: Center(child: Text('Error: User not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Issues'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => _showProfileDialog(context, authService),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Theme.of(context).colorScheme.primary,
              tabs: _statusTabs.map((status) {
                return Tab(text: IssueModel.getStatusDisplayName(status));
              }).toList(),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _statusTabs.map((status) {
          return _IssueListByStatus(
            candidateId: candidateId,
            status: status,
          );
        }).toList(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ReportIssueScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Report Issue'),
      ),
    );
  }

  void _showProfileDialog(BuildContext context, CivicAuthService authService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: ${authService.currentCandidate?.name}'),
            const SizedBox(height: 8),
            Text('Phone: ${authService.currentCandidate?.phone}'),
            const SizedBox(height: 8),
            Text('Total Issues: ${authService.currentCandidate?.totalIssuesReported ?? 0}'),
            const SizedBox(height: 8),
            Text('Resolved Issues: ${authService.currentCandidate?.resolvedIssues ?? 0}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await authService.logout();
              if (context.mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
            child: const Text('Logout'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _IssueListByStatus extends StatelessWidget {
  final String candidateId;
  final IssueStatus status;

  const _IssueListByStatus({
    required this.candidateId,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<IssueModel>>(
      stream: FirestoreService.getIssuesByStatus(candidateId, status),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final issues = snapshot.data ?? [];

        if (issues.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 80,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'No ${IssueModel.getStatusDisplayName(status).toLowerCase()} issues',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: issues.length,
          itemBuilder: (context, index) {
            final issue = issues[index];
            return _IssueCard(issue: issue);
          },
        );
      },
    );
  }
}

class _IssueCard extends StatelessWidget {
  final IssueModel issue;

  const _IssueCard({required this.issue});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => IssueDetailScreen(issueId: issue.id),
            ),
          );
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      issue.title,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _StatusChip(status: issue.status),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    _getCategoryIcon(issue.category),
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    IssueModel.getCategoryDisplayName(issue.category),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(issue.createdAt),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                issue.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (issue.assignedVolunteerName != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.person, size: 16, color: Colors.blue[700]),
                    const SizedBox(width: 4),
                    Text(
                      'Assigned to: ${issue.assignedVolunteerName}',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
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
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

class _StatusChip extends StatelessWidget {
  final IssueStatus status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case IssueStatus.submitted:
        color = Colors.blue;
        break;
      case IssueStatus.underReview:
        color = Colors.orange;
        break;
      case IssueStatus.assigned:
        color = Colors.purple;
        break;
      case IssueStatus.inProgress:
        color = Colors.amber;
        break;
      case IssueStatus.resolved:
        color = Colors.green;
        break;
      case IssueStatus.acknowledged:
        color = Colors.teal;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        IssueModel.getStatusDisplayName(status),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
