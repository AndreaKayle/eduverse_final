import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart'; // Ensure this matches your pubspec.yaml
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class TeacherCreateAssignmentScreen extends StatefulWidget {
  final String? moduleId;

  const TeacherCreateAssignmentScreen({super.key, this.moduleId});

  @override
  State<TeacherCreateAssignmentScreen> createState() =>
      _TeacherCreateAssignmentScreenState();
}

class _TeacherCreateAssignmentScreenState
    extends State<TeacherCreateAssignmentScreen> {
  final _supabase = Supabase.instance.client;
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _maxScoreController = TextEditingController(text: '100');

  String? _selectedModuleId;
  List<Map<String, dynamic>> _modules = [];
  List<Map<String, dynamic>> _assignments = [];
  DateTime? _dueDate;
  bool _isLoading = false;
  bool _isLoadingData = true;

  @override
  void initState() {
    super.initState();
    _selectedModuleId = widget.moduleId;
    _loadModulesAndAssignments();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _maxScoreController.dispose();
    super.dispose();
  }

  Future<void> _loadModulesAndAssignments() async {
    setState(() => _isLoadingData = true);

    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        if (mounted) setState(() => _isLoadingData = false);
        return;
      }

      // Load teacher's modules
      final modulesResponse = await _supabase
          .from('modules')
          .select('id, title, subject')
          .eq('teacher_id', userId)
          .order('title');

      // Load assignments
      final assignmentsResponse = await _supabase
          .from('assignments')
          .select('*, modules!inner(title, teacher_id)')
          .eq('modules.teacher_id', userId)
          .order('created_at', ascending: false);

      if (!mounted) return;

      final modules = List<Map<String, dynamic>>.from(modulesResponse);
      final assignments = List<Map<String, dynamic>>.from(assignmentsResponse);

      // Validate _selectedModuleId exists in the fetched modules
      // This prevents a crash if the moduleId passed in no longer exists
      if (_selectedModuleId != null) {
        final exists = modules.any((m) => m['id'] == _selectedModuleId);
        if (!exists) _selectedModuleId = null;
      }

      setState(() {
        _modules = modules;
        _assignments = assignments;
        _isLoadingData = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingData = false);
        _showError('Failed to load data: $e');
      }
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

  Future<void> _selectDueDate() async {
    final now = DateTime.now();
    // Ensure initialDate is not before firstDate
    final firstDate = now;
    final initialDate = _dueDate != null && _dueDate!.isAfter(firstDate)
        ? _dueDate!
        : now.add(const Duration(days: 7));

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          _dueDate = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _createAssignment() async {
    if (_titleController.text.trim().isEmpty) {
      _showError('Please enter a title');
      return;
    }

    if (_selectedModuleId == null) {
      _showError('Please select a module');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      await _supabase.from('assignments').insert({
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'module_id': _selectedModuleId,
        'due_date': _dueDate?.toIso8601String(),
        'max_score': int.tryParse(_maxScoreController.text) ?? 100,
        'created_by': userId,
      });

      if (mounted) {
        _showSuccess('Assignment created successfully!');
        _titleController.clear();
        _descriptionController.clear();
        _maxScoreController.text = '100';
        setState(() => _dueDate = null);
        _loadModulesAndAssignments();
      }
    } catch (e) {
      if (mounted) _showError('Failed to create assignment: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showEditDialog(Map<String, dynamic> assignment) {
    final titleController = TextEditingController(text: assignment['title']);
    final descController =
        TextEditingController(text: assignment['description'] ?? '');
    final scoreController =
        TextEditingController(text: assignment['max_score'].toString());
    DateTime? dueDate = assignment['due_date'] != null
        ? DateTime.parse(assignment['due_date'])
        : null;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Assignment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: scoreController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Max Score',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    // CRITICAL FIX: If editing an old assignment, the dueDate might be in the past.
                    // The firstDate must include the existing due date to avoid crashes.
                    final firstDate = (dueDate != null && dueDate!.isBefore(now))
                        ? dueDate!
                        : now;
                        
                    final date = await showDatePicker(
                      context: context,
                      initialDate: dueDate ?? now.add(const Duration(days: 7)),
                      firstDate: firstDate, 
                      lastDate: now.add(const Duration(days: 365)),
                    );
                    
                    if (date != null && context.mounted) {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                      );
                      if (time != null) {
                        setDialogState(() {
                          dueDate = DateTime(date.year, date.month, date.day,
                              time.hour, time.minute);
                        });
                      }
                    }
                  },
                  icon: const Icon(LucideIcons.calendar),
                  label: Text(
                    dueDate != null
                        ? '${dueDate!.month}/${dueDate!.day}/${dueDate!.year} ${dueDate!.hour}:${dueDate!.minute.toString().padLeft(2, '0')}'
                        : 'Set Due Date',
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
                await _updateAssignment(
                  assignment['id'],
                  titleController.text,
                  descController.text,
                  int.tryParse(scoreController.text) ?? 100,
                  dueDate,
                );
                if (mounted) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateAssignment(
    String assignmentId,
    String title,
    String description,
    int maxScore,
    DateTime? dueDate,
  ) async {
    try {
      await _supabase.from('assignments').update({
        'title': title,
        'description': description,
        'max_score': maxScore,
        'due_date': dueDate?.toIso8601String(),
      }).eq('id', assignmentId);

      if (mounted) {
        _showSuccess('Assignment updated successfully');
        _loadModulesAndAssignments();
      }
    } catch (e) {
      if (mounted) _showError('Failed to update assignment: $e');
    }
  }

  Future<void> _deleteAssignment(String assignmentId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Assignment'),
        content: Text(
            'Are you sure you want to delete "$title"?\n\nThis will also delete all student submissions.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _supabase.from('assignments').delete().eq('id', assignmentId);
      if (mounted) {
        _showSuccess('Assignment deleted successfully');
        _loadModulesAndAssignments();
      }
    } catch (e) {
      if (mounted) _showError('Failed to delete assignment: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignments'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/teacher-dashboard'),
        ),
      ),
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // Create Assignment Form
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gray300.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Create New Assignment',
                            style: AppTextStyles.h1),
                        const SizedBox(height: 20),

                        // Module Selector
                        DropdownButtonFormField<String>(
                          value: _selectedModuleId,
                          decoration: const InputDecoration(
                            labelText: 'Select Module *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(LucideIcons.bookOpen),
                          ),
                          items: _modules.map((module) {
                            return DropdownMenuItem(
                              value: module['id'] as String,
                              child: Text(
                                  '${module['title']} (${module['subject']})'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() => _selectedModuleId = value);
                          },
                        ),
                        const SizedBox(height: 16),

                        // Title
                        TextField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Assignment Title *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(LucideIcons.fileText),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Description
                        TextField(
                          controller: _descriptionController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(LucideIcons.alignLeft),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            // Max Score
                            Expanded(
                              child: TextField(
                                controller: _maxScoreController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Max Score',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(LucideIcons.star),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),

                            // Due Date
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _selectDueDate,
                                icon: const Icon(LucideIcons.calendar),
                                label: Text(
                                  _dueDate != null
                                      ? '${_dueDate!.month}/${_dueDate!.day}/${_dueDate!.year}'
                                      : 'Due Date',
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 56),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Create Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _createAssignment,
                            icon: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(LucideIcons.plus),
                            label: const Text('Create Assignment'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Assignments List
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Existing Assignments (${_assignments.length})',
                          style: AppTextStyles.h2,
                        ),
                        const SizedBox(height: 16),
                        if (_assignments.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(40),
                              child: Column(
                                children: [
                                  Icon(
                                    LucideIcons.clipboardList,
                                    size: 64,
                                    color: AppColors.gray400,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No assignments yet',
                                    style: TextStyle(
                                      color: AppColors.gray600,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          ..._assignments
                              .map((assignment) =>
                                  _buildAssignmentCard(assignment))
                              .toList(), // Ensure .toList() for cleaner widget tree
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildAssignmentCard(Map<String, dynamic> assignment) {
    final dueDate = assignment['due_date'] != null
        ? DateTime.parse(assignment['due_date'])
        : null;
    final isOverdue = dueDate != null && dueDate.isBefore(DateTime.now());

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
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
                        assignment['title'] ?? 'Untitled',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        // Safely access nested module title
                        assignment['modules']?['title'] ?? 'Unknown Module',
                        style: TextStyle(
                          color: AppColors.gray600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(LucideIcons.alignCenterVertical),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(LucideIcons.pen, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(LucideIcons.trash, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showEditDialog(assignment);
                    } else if (value == 'delete') {
                      _deleteAssignment(
                          assignment['id'], assignment['title'] ?? '');
                    }
                  },
                ),
              ],
            ),
            if (assignment['description'] != null &&
                assignment['description'].isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                assignment['description'],
                style: TextStyle(color: AppColors.gray700),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  LucideIcons.calendar,
                  size: 16,
                  color: isOverdue ? Colors.red : AppColors.gray500,
                ),
                const SizedBox(width: 4),
                Text(
                  dueDate != null
                      ? 'Due: ${dueDate.month}/${dueDate.day}/${dueDate.year}'
                      : 'No due date',
                  style: TextStyle(
                    color: isOverdue ? Colors.red : AppColors.gray600,
                    fontSize: 14,
                    fontWeight:
                        isOverdue ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                const Spacer(),
                Icon(
                  LucideIcons.star,
                  size: 16,
                  color: AppColors.gray500,
                ),
                const SizedBox(width: 4),
                Text(
                  '${assignment['max_score']} pts',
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
    );
  }
}