import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class TeacherSubmissionsScreen extends StatefulWidget {
  const TeacherSubmissionsScreen({super.key});

  @override
  State<TeacherSubmissionsScreen> createState() => _TeacherSubmissionsScreenState();
}

class _TeacherSubmissionsScreenState extends State<TeacherSubmissionsScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _submissions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSubmissions();
  }

  Future<void> _loadSubmissions() async {
    setState(() => _isLoading = true);
    
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      // Get all assignments from teacher's modules
      final assignments = await _supabase
          .from('assignments')
          .select('id, title, modules!inner(teacher_id)')
          .eq('modules.teacher_id', userId);

      final assignmentIds = assignments.map((a) => a['id']).toList();

      if (assignmentIds.isEmpty) {
        setState(() {
          _submissions = [];
          _isLoading = false;
        });
        return;
      }

      // Get submissions for these assignments
      final submissionsData = await _supabase
          .from('submissions')
          .select('''
            *,
            assignments(title, max_score),
            profiles!submissions_student_id_fkey(full_name, email)
          ''')
          .inFilter('assignment_id', assignmentIds)
          .order('submitted_at', ascending: false);

      setState(() {
        _submissions = submissionsData.map((s) {
          return {
            'id': s['id'],
            'student_name': s['profiles']?['full_name'] ?? 'Unknown Student',
            'student_email': s['profiles']?['email'] ?? '',
            'assignment_title': s['assignments']?['title'] ?? 'Unknown Assignment',
            'content': s['content'] ?? '',
            'file_url': s['file_url'],
            'status': s['status'] ?? 'submitted',
            'score': s['score'],
            'max_score': s['assignments']?['max_score'] ?? 100,
            'feedback': s['feedback'] ?? '',
            'submitted_at': s['submitted_at'],
            'assignment_id': s['assignment_id'],
            'student_id': s['student_id'],
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Failed to load submissions: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showGradingDialog(Map<String, dynamic> submission) {
    final scoreController = TextEditingController(
      text: submission['score']?.toString() ?? '',
    );
    final feedbackController = TextEditingController(
      text: submission['feedback'] ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Grade: ${submission['assignment_title']}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Student: ${submission['student_name']}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Student Answer:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(submission['content'] ?? 'No content provided'),
              ),
              if (submission['file_url'] != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    // Open file URL
                    _showSuccess('File URL: ${submission['file_url']}');
                  },
                  icon: const Icon(LucideIcons.download),
                  label: const Text('View Attached File'),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: scoreController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Score (out of ${submission['max_score']})',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: feedbackController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Feedback',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _gradeSubmission(
                submission['id'],
                int.tryParse(scoreController.text) ?? 0,
                feedbackController.text,
              );
              if (mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save Grade'),
          ),
        ],
      ),
    );
  }

  Future<void> _gradeSubmission(String submissionId, int score, String feedback) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      await _supabase
          .from('submissions')
          .update({
            'score': score,
            'feedback': feedback,
            'status': 'graded',
            'graded_at': DateTime.now().toIso8601String(),
            'graded_by': userId,
          })
          .eq('id', submissionId);

      _showSuccess('Submission graded successfully');
      _loadSubmissions();
    } catch (e) {
      _showError('Failed to grade submission: $e');
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'graded':
        return Colors.green;
      case 'submitted':
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.month}/${date.day}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _submissions.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: _loadSubmissions,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(20),
                              itemCount: _submissions.length,
                              itemBuilder: (context, index) {
                                return _buildSubmissionCard(_submissions[index]);
                              },
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Student Submissions', style: AppTextStyles.h1),
                  const SizedBox(height: 4),
                  Text(
                    '${_submissions.length} submissions',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray600),
                  ),
                ],
              ),
              IconButton(
                onPressed: _loadSubmissions,
                icon: const Icon(LucideIcons.refreshCw),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            LucideIcons.fileText,
            size: 64,
            color: AppColors.gray400,
          ),
          const SizedBox(height: 16),
          Text(
            'No submissions yet',
            style: AppTextStyles.h2.copyWith(color: AppColors.gray600),
          ),
          const SizedBox(height: 8),
          Text(
            'Student submissions will appear here',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray500),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> submission) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showGradingDialog(submission),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          submission['assignment_title'],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          submission['student_name'],
                          style: TextStyle(
                            color: AppColors.gray600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(submission['status']).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      submission['status'].toString().toUpperCase(),
                      style: TextStyle(
                        color: _getStatusColor(submission['status']),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                submission['content'],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.gray700),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    LucideIcons.calendar,
                    size: 16,
                    color: AppColors.gray500,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatDate(submission['submitted_at']),
                    style: TextStyle(
                      color: AppColors.gray600,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  if (submission['status'] == 'graded') ...[
                    Icon(
                      LucideIcons.star,
                      size: 16,
                      color: Colors.amber,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${submission['score']}/${submission['max_score']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
