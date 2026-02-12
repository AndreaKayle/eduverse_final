import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:eduverse/students/utils/app_colors.dart';
import 'dart:io';

class AssignmentsScreen extends StatefulWidget {
  const AssignmentsScreen({super.key});

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _assignments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    setState(() => _isLoading = true);
    
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      // Get enrolled modules
      final enrollments = await _supabase
          .from('enrollments')
          .select('module_id')
          .eq('student_id', userId);

      final moduleIds = enrollments.map((e) => e['module_id']).toList();

      if (moduleIds.isEmpty) {
        setState(() {
          _assignments = [];
          _isLoading = false;
        });
        return;
      }

      // Get assignments for enrolled modules
      final assignmentsData = await _supabase
          .from('assignments')
          .select('*, modules(title)')
          .inFilter('module_id', moduleIds)
          .order('due_date', ascending: true);

      // Get submissions for these assignments
      final assignmentIds = assignmentsData.map((a) => a['id']).toList();
      
      List<Map<String, dynamic>> submissions = [];
      if (assignmentIds.isNotEmpty) {
        submissions = await _supabase
            .from('submissions')
            .select('*')
            .eq('student_id', userId)
            .inFilter('assignment_id', assignmentIds);
      }

      // Combine data
      final assignments = assignmentsData.map((assignment) {
        final submission = submissions.firstWhere(
          (s) => s['assignment_id'] == assignment['id'],
          orElse: () => {},
        );

        return {
          ...assignment,
          'submission': submission.isEmpty ? null : submission,
          'module_title': assignment['modules']?['title'] ?? 'Unknown Module',
        };
      }).toList();

      setState(() {
        _assignments = assignments;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Failed to load assignments: $e');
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

  String _getStatusText(Map<String, dynamic> assignment) {
    final submission = assignment['submission'];
    
    if (submission == null) return 'Not submitted';
    
    final status = submission['status'] as String;
    if (status == 'graded') {
      return 'Graded: ${submission['score']}/${assignment['max_score']}';
    } else if (status == 'submitted') {
      return 'Submitted';
    } else {
      return 'Draft';
    }
  }

  Color _getStatusColor(Map<String, dynamic> assignment) {
    final submission = assignment['submission'];
    
    if (submission == null) {
      final dueDate = assignment['due_date'] != null 
          ? DateTime.parse(assignment['due_date']) 
          : null;
      if (dueDate != null && dueDate.isBefore(DateTime.now())) {
        return Colors.red;
      }
      return AppColors.gray500;
    }
    
    final status = submission['status'] as String;
    if (status == 'graded') return Colors.green;
    if (status == 'submitted') return Colors.blue;
    return Colors.orange;
  }

  void _showSubmissionDialog(Map<String, dynamic> assignment) {
    final contentController = TextEditingController(
      text: assignment['submission']?['content'] ?? '',
    );
    String? selectedFilePath;
    String? selectedFileName;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Submit: ${assignment['title']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Answer/Description:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: contentController,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: 'Enter your answer or description here...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Attach File (optional):',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () async {
                    final result = await FilePicker.platform.pickFiles();
                    if (result != null) {
                      setDialogState(() {
                        selectedFilePath = result.files.single.path;
                        selectedFileName = result.files.single.name;
                      });
                    }
                  },
                  icon: const Icon(Icons.attach_file),
                  label: Text(selectedFileName ?? 'Choose File'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
                if (selectedFileName != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accentLavender,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.file_present, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            selectedFileName!,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () {
                            setDialogState(() {
                              selectedFilePath = null;
                              selectedFileName = null;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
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
                await _submitAssignment(
                  assignment['id'],
                  contentController.text,
                  selectedFilePath,
                );
                if (mounted) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitAssignment(
    String assignmentId,
    String content,
    String? filePath,
  ) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      String? fileUrl;

      // Upload file if provided
      if (filePath != null) {
        final file = File(filePath);
        final fileExt = filePath.split('.').last;
        final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        
        final fileBytes = await file.readAsBytes();
        
        await _supabase.storage
            .from('submissions')
            .uploadBinary(fileName, fileBytes);

        fileUrl = _supabase.storage
            .from('submissions')
            .getPublicUrl(fileName);
      }

      // Check if submission exists
      final existing = await _supabase
          .from('submissions')
          .select('id')
          .eq('assignment_id', assignmentId)
          .eq('student_id', userId)
          .maybeSingle();

      if (existing != null) {
        // Update existing submission
        await _supabase
            .from('submissions')
            .update({
              'content': content,
              if (fileUrl != null) 'file_url': fileUrl,
              'status': 'submitted',
              'submitted_at': DateTime.now().toIso8601String(),
            })
            .eq('id', existing['id']);
      } else {
        // Create new submission
        await _supabase
            .from('submissions')
            .insert({
              'assignment_id': assignmentId,
              'student_id': userId,
              'content': content,
              'file_url': fileUrl,
              'status': 'submitted',
            });
      }

      _showSuccess('Assignment submitted successfully!');
      _loadAssignments();
    } catch (e) {
      _showError('Failed to submit assignment: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Assignments'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _assignments.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.assignment_outlined,
                        size: 64,
                        color: AppColors.gray400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No assignments yet',
                        style: TextStyle(
                          fontSize: 18,
                          color: AppColors.gray600,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadAssignments,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _assignments.length,
                    itemBuilder: (context, index) {
                      final assignment = _assignments[index];
                      final dueDate = assignment['due_date'] != null
                          ? DateTime.parse(assignment['due_date'])
                          : null;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          onTap: () => _showSubmissionDialog(assignment),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        assignment['title'] ?? 'Untitled',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(assignment).withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _getStatusText(assignment),
                                        style: TextStyle(
                                          color: _getStatusColor(assignment),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  assignment['module_title'],
                                  style: TextStyle(
                                    color: AppColors.gray600,
                                    fontSize: 14,
                                  ),
                                ),
                                if (assignment['description'] != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    assignment['description'],
                                    style: TextStyle(
                                      color: AppColors.gray700,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      size: 16,
                                      color: AppColors.gray500,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      dueDate != null
                                          ? 'Due: ${dueDate.month}/${dueDate.day}/${dueDate.year}'
                                          : 'No due date',
                                      style: TextStyle(
                                        color: AppColors.gray600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const Spacer(),
                                    Icon(
                                      Icons.star,
                                      size: 16,
                                      color: AppColors.gray500,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${assignment['max_score'] ?? 100} points',
                                      style: TextStyle(
                                        color: AppColors.gray600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
