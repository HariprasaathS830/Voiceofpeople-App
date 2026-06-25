import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../services/civic_auth_service.dart';
import '../services/firestore_service.dart';
import '../models/issue_model.dart';
import 'volunteer_issue_detail_screen.dart';

class NewVolunteerDashboard extends StatefulWidget {
  const NewVolunteerDashboard({super.key});

  @override
  State<NewVolunteerDashboard> createState() => _NewVolunteerDashboardState();
}

class _NewVolunteerDashboardState extends State<NewVolunteerDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isUpdatingLocation = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _startLocationUpdates() async {
    final authService = Provider.of<CivicAuthService>(context, listen: false);
    if (authService.currentVolunteer?.isOnline == true) {
      _updateLocation();
    }
  }

  Future<void> _updateLocation() async {
    if (_isUpdatingLocation) return;

    setState(() => _isUpdatingLocation = true);

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final authService = Provider.of<CivicAuthService>(context, listen: false);
      await authService.updateVolunteerLocation(
        position.latitude,
        position.longitude,
      );
    } catch (e) {
      // Silently fail - location update is not critical
    } finally {
      setState(() => _isUpdatingLocation = false);
    }

    // Update location every 2 minutes if online
    final authService = Provider.of<CivicAuthService>(context, listen: false);
    if (authService.currentVolunteer?.isOnline == true) {
      Future.delayed(const Duration(minutes: 2), _updateLocation);
    }
  }

  Future<void> _toggleOnlineStatus(bool isOnline) async {
    final authService = Provider.of<CivicAuthService>(context, listen: false);
    await authService.updateVolunteerOnlineStatus(isOnline);

    if (isOnline) {
      _updateLocation();
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isOnline ? 'You are now online' : 'You are now offline'),
          backgroundColor: isOnline ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<CivicAuthService>(context);
    final volunteer = authService.currentVolunteer;

    if (volunteer == null) {
      return const Scaffold(
        body: Center(child: Text('Error: Volunteer not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Volunteer Dashboard'),
        actions: [
          // Online/Offline Toggle
          Row(
            children: [
              Text(
                volunteer.isOnline ? 'Online' : 'Offline',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(width: 8),
              Switch(
                value: volunteer.isOnline,
                onChanged: _toggleOnlineStatus,
                activeColor: Colors.green,
              ),
            ],
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => _showProfileDialog(context, authService),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Assigned'),
            Tab(text: 'Active'),
            Tab(text: 'Completed'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _IssueList(
            volunteerId: volunteer.id,
            type: _IssueListType.assigned,
          ),
          _IssueList(
            volunteerId: volunteer.id,
            type: _IssueListType.active,
          ),
          _IssueList(
            volunteerId: volunteer.id,
            type: _IssueListType.completed,
          ),
        ],
      ),
    );
  }

  void _showProfileDialog(BuildContext context, CivicAuthService authService) {
    final volunteer = authService.currentVolunteer!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID: ${volunteer.id}'),
            const SizedBox(height: 8),
            Text('Name: ${volunteer.name}'),
            const SizedBox(height: 8),
            Text('Phone: ${volunteer.phone}'),
            const SizedBox(height: 8),
            Text('Area: ${volunteer.area}'),
            const SizedBox(height: 8),
            Text('Total Assigned: ${volunteer.totalAssignedIssues}'),
            const SizedBox(height: 8),
            Text('Completed: ${volunteer.completedIssues}'),
            const SizedBox(height: 8),
            Text('Success Rate: ${volunteer.successRate.toStringAsFixed(1)}%'),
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

enum _IssueListType { assigned, active, completed }

class _IssueList extends StatelessWidget {
  final String volunteerId;
  final _IssueListType type;

  const _IssueList({
    required this.volunteerId,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    Stream<List<IssueModel>> stream;

    switch (type) {
      case _IssueListType.assigned:
        stream = FirestoreService.getPendingIssuesForVolunteer(volunteerId);
        break;
      case _IssueListType.active:
        stream = FirestoreService.getActiveIssuesForVolunteer(volunteerId);
        break;
      case _IssueListType.completed:
        stream = FirestoreService.getCompletedIssuesForVolunteer(volunteerId);
        break;
    }

    return StreamBuilder<List<IssueModel>>(
      stream: stream,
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
                  'No ${_getTypeName()} issues',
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
            return _VolunteerIssueCard(
              issue: issue,
              type: type,
            );
          },
        );
      },
    );
  }

  String _getTypeName() {
    switch (type) {
      case _IssueListType.assigned:
        return 'assigned';
      case _IssueListType.active:
        return 'active';
      case _IssueListType.completed:
        return 'completed';
    }
  }
}

class _VolunteerIssueCard extends StatelessWidget {
  final IssueModel issue;
  final _IssueListType type;

  const _VolunteerIssueCard({
    required this.issue,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => VolunteerIssueDetailScreen(issue: issue),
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
                  if (type == _IssueListType.assigned)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.withOpacity(0.3)),
                      ),
                      child: const Text(
                        'New',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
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
                  Icon(Icons.person, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    issue.candidateName,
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
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.red[700]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      issue.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              if (type == _IssueListType.assigned) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => VolunteerIssueDetailScreen(issue: issue),
                            ),
                          );
                        },
                        icon: const Icon(Icons.visibility, size: 18),
                        label: const Text('View Details'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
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
}
