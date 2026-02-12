import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:eduverse/students/utils/app_colors.dart';

class ModulesScreen extends StatefulWidget {
  final VoidCallback onBack;

  const ModulesScreen({super.key, required this.onBack});

  @override
  State<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends State<ModulesScreen>
    with TickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  late AnimationController _headerController;
  late AnimationController _progressController;
  List<AnimationController> _moduleControllers = [];

  List<Map<String, dynamic>> modules = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _headerController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();

    _progressController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _progressController.forward();
    });

    _loadModules();
  }

  @override
  void dispose() {
    _headerController.dispose();
    _progressController.dispose();
    for (var controller in _moduleControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadModules() async {
    setState(() => _isLoading = true);

    try {
      // Load all active modules
      final data = await _supabase
          .from('modules')
          .select('*, lessons(count)')
          .eq('status', 'active')
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        modules = List<Map<String, dynamic>>.from(data);
        _isLoading = false;

        // Initialize module controllers
        _moduleControllers = List.generate(
          modules.length,
          (index) => AnimationController(
            duration: const Duration(milliseconds: 800),
            vsync: this,
          ),
        );

        // Animate modules
        for (var i = 0; i < _moduleControllers.length; i++) {
          Future.delayed(Duration(milliseconds: 100 * i), () {
            if (mounted) _moduleControllers[i].forward();
          });
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load modules: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.white, Color(0xFFF3F0FF)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            FadeTransition(
              opacity: _headerController,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -0.2),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: _headerController,
                  curve: Curves.easeOut,
                )),
                child: _buildHeader(),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : modules.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: _loadModules,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                            itemCount: modules.length,
                            itemBuilder: (context, index) {
                              return _buildModuleCard(modules[index], index);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.school,
            size: 80,
            color: AppColors.gray400,
          ),
          const SizedBox(height: 16),
          const Text(
            'No modules available',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.gray700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check back later for new content',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.gray500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.purple, AppColors.purpleDark],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.purple.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, color: AppColors.white),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(height: 16),
          Text(
            'History Course',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Learning Modules',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleCard(Map<String, dynamic> module, int index) {
    final lessonCount = module['lessons']?.length ?? 0;

    return AnimatedBuilder(
      animation: _moduleControllers.isNotEmpty && index < _moduleControllers.length
          ? _moduleControllers[index]
          : AlwaysStoppedAnimation(1.0),
      builder: (context, child) {
        final controller = _moduleControllers.isNotEmpty && index < _moduleControllers.length
            ? _moduleControllers[index]
            : null;
        
        return Transform.translate(
          offset: Offset(
            0,
            20 * (1 - (controller?.value ?? 1.0)),
          ),
          child: Opacity(
            opacity: controller?.value ?? 1.0,
            child: GestureDetector(
              onTap: () {
                // Navigate to module lessons screen
                context.push(
                  '/student-module-lessons',
                  extra: {
                    'moduleId': module['id'],
                    'moduleName': module['title'] ?? 'Module',
                  },
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.2),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.1),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.book,
                          color: AppColors.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              module['title'] ?? 'Untitled Module',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.gray800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              module['subject'] ?? 'General',
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.gray600,
                              ),
                            ),
                            if (module['description'] != null &&
                                module['description'].toString().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                module['description'],
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.gray500,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.gray100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.book_outlined,
                                        size: 14,
                                        color: AppColors.gray600,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$lessonCount lessons',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.gray700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 16,
                                  color: AppColors.gray400,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
