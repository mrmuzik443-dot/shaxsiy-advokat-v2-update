import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/case_file.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/providers/cabinet_providers.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/models/case_task.dart';
import 'package:shaxsiy_advokat_v2/features/case/presentation/providers/case_task_providers.dart';
import 'package:shaxsiy_advokat_v2/features/case_completion/presentation/providers/case_completion_providers.dart';
import 'package:shaxsiy_advokat_v2/features/chat/presentation/widgets/case_chat_tab.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_profile_page.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/pages/reassign_lawyer_page.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/models/case_payment.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/constants/payment_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/presentation/providers/payment_providers.dart';
import 'package:shaxsiy_advokat_v2/features/payment/presentation/widgets/case_payment_tab.dart';
import 'package:shaxsiy_advokat_v2/features/rating/presentation/pages/case_rating_page.dart';
import 'package:shaxsiy_advokat_v2/features/rating/presentation/providers/rating_providers.dart';
import 'package:url_launcher/url_launcher.dart';

class CaseWorkspacePage extends ConsumerStatefulWidget {
  const CaseWorkspacePage({
    super.key,
    required this.caseId,
  });

  final String caseId;

  @override
  ConsumerState<CaseWorkspacePage> createState() => _CaseWorkspacePageState();
}

class _CaseWorkspacePageState extends ConsumerState<CaseWorkspacePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _isCompletingCase = false;
  bool _handledMissingCase = false;
  bool _isTogglingBookmark = false;

  static const _tasksTabIndex = 2;
  static const _infoTabIndex = 5;
  static const _updateComingMessage =
      'Ushbu funksiya keyingi yangilanishda qo\'shiladi.';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showFeatureUnavailable() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(_updateComingMessage),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _goToTab(int index) {
    if (index < 0 || index >= _tabController.length) return;
    _tabController.animateTo(index);
  }

  Future<void> _openFile(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _toggleBookmark(LegalCase legalCase) async {
    if (_isTogglingBookmark) return;
    setState(() => _isTogglingBookmark = true);
    try {
      await ref.read(cabinetRepositoryProvider).setCasePinned(
            caseId: legalCase.id,
            isPinned: !legalCase.isPinned,
          );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saqlab bo\'lmadi: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isTogglingBookmark = false);
      }
    }
  }

  void _handleMissingCase() {
    if (_handledMissingCase || !mounted) return;
    _handledMissingCase = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Ish topilmadi.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  void _openLawyerProfile(LegalCase legalCase) {
    if (legalCase.lawyerId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LawyerProfilePage(lawyerId: legalCase.lawyerId),
      ),
    );
  }

  void _openCounterparty(LegalCase legalCase, bool viewerIsLawyer) {
    // Clients open the lawyer's public profile; lawyers jump to the client's
    // info (there is no public client profile page).
    if (viewerIsLawyer) {
      _goToTab(_infoTabIndex);
    } else {
      _openLawyerProfile(legalCase);
    }
  }

  void _openRating(LegalCase legalCase) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CaseRatingPage(caseId: legalCase.id),
      ),
    );
  }

  void _openReassign(LegalCase legalCase) {
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ReassignLawyerPage(legalCase: legalCase),
      ),
    );
  }

  // ---- Tasks ---------------------------------------------------------------

  Future<void> _openTaskEditor(LegalCase legalCase, {CaseTask? task}) async {
    final result = await showModalBottomSheet<_TaskDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TaskEditorSheet(task: task),
    );
    if (result == null || !mounted) return;

    final repository = ref.read(caseTaskRepositoryProvider);
    try {
      if (task == null) {
        await repository.createTask(
          caseId: legalCase.id,
          title: result.title,
          description: result.description,
          deadline: result.deadline,
          priority: result.priority,
        );
      } else {
        await repository.updateTask(
          caseId: legalCase.id,
          taskId: task.id,
          title: result.title,
          description: result.description,
          deadline: result.deadline,
          priority: result.priority,
        );
      }
      _goToTab(_tasksTabIndex);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Vazifa saqlanmadi: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _toggleTask(LegalCase legalCase, CaseTask task) async {
    try {
      await ref.read(caseTaskRepositoryProvider).setStatus(
            caseId: legalCase.id,
            taskId: task.id,
            status: task.isDone ? CaseTaskStatus.todo : CaseTaskStatus.done,
          );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Vazifa yangilanmadi: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteTask(LegalCase legalCase, CaseTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Vazifani o\'chirish'),
          content: const Text('Ushbu vazifani o\'chirmoqchimisiz?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Bekor qilish'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(backgroundColor: HomeColors.burgundy),
              child: const Text('O\'chirish'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    try {
      await ref.read(caseTaskRepositoryProvider).deleteTask(
            caseId: legalCase.id,
            taskId: task.id,
          );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Vazifa o\'chirilmadi: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ---- More actions --------------------------------------------------------

  Future<void> _showMoreActions(LegalCase legalCase) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isClient = currentUserId == legalCase.clientId;
    var hasRating = false;
    if (legalCase.isCompleted && isClient) {
      hasRating = await ref
          .read(ratingRepositoryProvider)
          .watchHasRatingForCase(legalCase.id)
          .first;
    }
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: HomeColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: HomeColors.mutedText.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              if (legalCase.canCompleteCase)
                ListTile(
                  leading: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: HomeColors.burgundy,
                  ),
                  title: const Text('Ishni yakunlash'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _confirmCompleteCase(legalCase);
                  },
                ),
              if (legalCase.isCompleted && isClient && !hasRating)
                ListTile(
                  leading: const Icon(
                    Icons.star_outline_rounded,
                    color: HomeColors.burgundy,
                  ),
                  title: const Text('Advokatni baholash'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openRating(legalCase);
                  },
                ),
              if (legalCase.lawyerId.isNotEmpty)
                ListTile(
                  leading: const Icon(
                    Icons.person_outline_rounded,
                    color: HomeColors.burgundy,
                  ),
                  title: const Text('Advokat profilini ko\'rish'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openLawyerProfile(legalCase);
                  },
                ),
              if (!legalCase.canCompleteCase &&
                  !(legalCase.isCompleted && isClient && !hasRating))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Text(
                    legalCase.isCompleted
                        ? 'Ish yakunlangan.'
                        : 'To\'lov amalga oshirilgach ishni yakunlash mumkin bo\'ladi.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: HomeColors.mutedText,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmCompleteCase(LegalCase legalCase) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Ishni yakunlash'),
          content: const Text(
            'Ishni yakunlamoqchimisiz? Yakunlangandan keyin chat va to\'lov o\'zgartirilmaydi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Bekor qilish'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: HomeColors.burgundy,
              ),
              child: const Text('Yakunlash'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    setState(() => _isCompletingCase = true);

    try {
      await ref.read(caseCompletionRepositoryProvider).completeCase(
            caseId: legalCase.id,
            completedBy: currentUserId,
            clientId: legalCase.clientId,
            lawyerId: legalCase.lawyerId,
            caseNumber: legalCase.caseNumber,
          );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ish yakunlanmadi: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isCompletingCase = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final caseAsync = ref.watch(caseStreamProvider(widget.caseId));
    final tasksAsync = ref.watch(caseTasksStreamProvider(widget.caseId));
    final tasks = tasksAsync.asData?.value ?? const <CaseTask>[];

    ref.listen(caseStreamProvider(widget.caseId), (previous, next) {
      if (next.hasError) {
        _handleMissingCase();
        return;
      }
      next.whenData((legalCase) {
        if (legalCase == null) {
          _handleMissingCase();
        }
      });
    });

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Ish maydoni',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
        actions: [
          caseAsync.maybeWhen(
            data: (legalCase) => legalCase == null
                ? const SizedBox.shrink()
                : IconButton(
                    onPressed: _isTogglingBookmark
                        ? null
                        : () => _toggleBookmark(legalCase),
                    icon: Icon(
                      legalCase.isPinned
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: legalCase.isPinned
                          ? HomeColors.burgundy
                          : HomeColors.titleText,
                    ),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
          caseAsync.maybeWhen(
            data: (legalCase) => legalCase == null
                ? const SizedBox.shrink()
                : IconButton(
                    onPressed: _isCompletingCase
                        ? null
                        : () => _showMoreActions(legalCase),
                    icon: const Icon(Icons.more_vert_rounded),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: caseAsync.when(
        loading: () => const _WorkspaceLoading(),
        error: (_, _) => const SizedBox.shrink(),
        data: (legalCase) {
          if (legalCase == null) {
            return const SizedBox.shrink();
          }

          final currentUid = FirebaseAuth.instance.currentUser?.uid;
          final viewerIsLawyer =
              currentUid != null && currentUid == legalCase.lawyerId;
          final unreadCount =
              viewerIsLawyer ? legalCase.unreadLawyer : legalCase.unreadClient;
          final openTasks = tasks.where((t) => !t.isDone).length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: _HeaderCard(
                  legalCase: legalCase,
                  viewerIsLawyer: viewerIsLawyer,
                  onOpenCounterparty: () =>
                      _openCounterparty(legalCase, viewerIsLawyer),
                ),
              ),
              if (!viewerIsLawyer && legalCase.isLawyerRejected) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _ReassignBanner(
                    onChoose: () => _openReassign(legalCase),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _StatsStrip(
                unread: unreadCount,
                documents: legalCase.files.length,
                tasks: tasks.length,
                paidAmount: legalCase.paidAmount,
                deadline: legalCase.deadline,
              ),
              const SizedBox(height: 12),
              _WorkspaceTabBar(
                controller: _tabController,
                documentsCount: legalCase.files.length,
                tasksCount: openTasks,
                paymentsCount:
                    legalCase.paymentStatus == PaymentStatus.pending ? 0 : 1,
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    CaseChatTab(
                      legalCase: legalCase,
                      readOnly: legalCase.isCompleted,
                    ),
                    _DocumentsTab(
                      files: legalCase.files,
                      canManage: viewerIsLawyer,
                      onOpenFile: _openFile,
                      onDelete: _showFeatureUnavailable,
                    ),
                    _TasksTab(
                      caseId: legalCase.id,
                      readOnly: legalCase.isCompleted,
                      onAddTask: () => _openTaskEditor(legalCase),
                      onEditTask: (task) =>
                          _openTaskEditor(legalCase, task: task),
                      onToggleTask: (task) => _toggleTask(legalCase, task),
                      onDeleteTask: (task) => _deleteTask(legalCase, task),
                    ),
                    CasePaymentTab(legalCase: legalCase),
                    _TimelineTab(legalCase: legalCase),
                    _InfoTab(legalCase: legalCase),
                  ],
                ),
              ),
              _QuickActionsFooter(
                onAddTask: legalCase.isCompleted
                    ? _showFeatureUnavailable
                    : () => _openTaskEditor(legalCase),
                onSendDocument: _showFeatureUnavailable,
                onAddNote: _showFeatureUnavailable,
                onCall: _showFeatureUnavailable,
                onMore: _showFeatureUnavailable,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WorkspaceLoading extends StatelessWidget {
  const _WorkspaceLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: HomeColors.burgundy,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.legalCase,
    required this.viewerIsLawyer,
    required this.onOpenCounterparty,
  });

  final LegalCase legalCase;
  final bool viewerIsLawyer;
  final VoidCallback onOpenCounterparty;

  @override
  Widget build(BuildContext context) {
    final statusColor = CaseStatus.colorFor(legalCase.status);
    final statusLabel = CaseStatus.labelFor(legalCase.status);
    final createdDate = legalCase.createdAt ?? legalCase.updatedAt;
    final caseNumber = CabinetFormatters.formatCaseNumber(
      legalCase.caseNumber.isNotEmpty ? legalCase.caseNumber : legalCase.id,
    );

    final counterpartyName = viewerIsLawyer
        ? (legalCase.clientName.trim().isNotEmpty
            ? legalCase.clientName
            : 'Mijoz')
        : (legalCase.lawyerName.trim().isNotEmpty
            ? legalCase.lawyerName
            : 'Advokat');
    final counterpartyRole = viewerIsLawyer ? 'Mijoz' : 'Advokat';
    final counterpartyPhoto =
        viewerIsLawyer ? legalCase.clientPhotoUrl : legalCase.lawyerPhotoUrl;
    final isOnline = legalCase.lastActivity != null &&
        DateTime.now().difference(legalCase.lastActivity!).inMinutes < 5;
    // "Takliflar kutilmoqda": no lawyer accepted yet, so there is no
    // counterparty to show on the client's info card.
    final awaitingLawyer =
        legalCase.status == CaseStatus.waitingForOffers ||
            legalCase.lawyerId.trim().isEmpty;

    return _WorkspaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatusPill(color: statusColor, label: statusLabel),
              const Spacer(),
              if (caseNumber.isNotEmpty)
                Text(
                  caseNumber,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.mutedText,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      legalCase.title.isNotEmpty ? legalCase.title : 'Ish',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: HomeColors.titleText,
                      ),
                    ),
                    if (legalCase.category.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        legalCase.category,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: HomeColors.burgundy.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 13,
                          color: HomeColors.mutedText,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          CabinetFormatters.formatDate(createdDate),
                          style: const TextStyle(
                            fontSize: 12,
                            color: HomeColors.mutedText,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: HomeColors.mutedText,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Yaratilgan: ${CabinetFormatters.formatTime(createdDate)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: HomeColors.mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!awaitingLawyer) ...[
                const SizedBox(width: 12),
                _CounterpartyBlock(
                  name: counterpartyName,
                  role: counterpartyRole,
                  photoUrl: counterpartyPhoto,
                  isOnline: isOnline,
                  onTap: onOpenCounterparty,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _CounterpartyBlock extends StatelessWidget {
  const _CounterpartyBlock({
    required this.name,
    required this.role,
    required this.photoUrl,
    required this.isOnline,
    required this.onTap,
  });

  final String name;
  final String role;
  final String? photoUrl;
  final bool isOnline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.trim().isNotEmpty;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 150,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: HomeColors.avatarBackground,
              backgroundImage: hasPhoto ? NetworkImage(photoUrl!) : null,
              child: hasPhoto
                  ? null
                  : const Icon(
                      Icons.person_rounded,
                      color: HomeColors.burgundy,
                      size: 22,
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.titleText,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    role,
                    style: const TextStyle(
                      fontSize: 11,
                      color: HomeColors.mutedText,
                    ),
                  ),
                  if (isOnline) ...[
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2E7D32),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Onlayn',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: HomeColors.mutedText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reassign banner (private request declined -> pick another lawyer)
// ---------------------------------------------------------------------------

class _ReassignBanner extends StatelessWidget {
  const _ReassignBanner({required this.onChoose});

  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFEF6C00);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, size: 20, color: accent),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Advokat murojaatni rad etdi',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: HomeColors.titleText,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Xuddi shu murojaatni boshqa advokatga yuborishingiz '
                      'mumkin. Ma\'lumotlar saqlanib qoladi.',
                      style: TextStyle(
                        fontSize: 12,
                        color: HomeColors.mutedText,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onChoose,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.person_search_rounded, size: 18),
              label: const Text(
                'Boshqa advokat tanlash',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Top statistics strip
// ---------------------------------------------------------------------------

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({
    required this.unread,
    required this.documents,
    required this.tasks,
    required this.paidAmount,
    required this.deadline,
  });

  final int unread;
  final int documents;
  final int tasks;
  final double paidAmount;
  final DateTime? deadline;

  @override
  Widget build(BuildContext context) {
    final remainingDays = deadline?.difference(DateTime.now()).inDays;

    return SizedBox(
      height: 74,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _StatCard(
            icon: Icons.chat_bubble_rounded,
            color: HomeColors.burgundy,
            value: '$unread',
            label: 'Xabarlar',
          ),
          _StatCard(
            icon: Icons.description_rounded,
            color: const Color(0xFF2E7D32),
            value: '$documents',
            label: 'Hujjatlar',
          ),
          _StatCard(
            icon: Icons.check_box_rounded,
            color: const Color(0xFF1565C0),
            value: '$tasks',
            label: 'Vazifalar',
          ),
          _StatCard(
            icon: Icons.account_balance_wallet_rounded,
            color: const Color(0xFFEF9A00),
            value: _groupThousands(paidAmount),
            label: 'To\'langan',
          ),
          _StatCard(
            icon: Icons.schedule_rounded,
            color: HomeColors.mutedText,
            value: remainingDays == null
                ? '—'
                : '${remainingDays < 0 ? 0 : remainingDays} kun',
            label: 'Qolgan muddat',
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: HomeColors.titleText,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: HomeColors.mutedText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab bar
// ---------------------------------------------------------------------------

class _WorkspaceTabBar extends StatelessWidget {
  const _WorkspaceTabBar({
    required this.controller,
    required this.documentsCount,
    required this.tasksCount,
    required this.paymentsCount,
  });

  final TabController controller;
  final int documentsCount;
  final int tasksCount;
  final int paymentsCount;

  @override
  Widget build(BuildContext context) {
    return TabBar(
      controller: controller,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      labelColor: HomeColors.burgundy,
      unselectedLabelColor: HomeColors.mutedText,
      labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      unselectedLabelStyle:
          const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      indicatorColor: HomeColors.burgundy,
      indicatorWeight: 2.5,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: HomeColors.burgundy.withValues(alpha: 0.08),
      tabs: [
        const Tab(text: 'Chat'),
        _CountTab(label: 'Hujjatlar', count: documentsCount),
        _CountTab(label: 'Vazifalar', count: tasksCount),
        _CountTab(label: 'To\'lovlar', count: paymentsCount),
        const Tab(text: 'Timeline'),
        const Tab(text: 'Ma\'lumotlar'),
      ],
    );
  }
}

class _CountTab extends StatelessWidget {
  const _CountTab({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: HomeColors.burgundy.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.burgundy,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tasks tab
// ---------------------------------------------------------------------------

class _TasksTab extends ConsumerWidget {
  const _TasksTab({
    required this.caseId,
    required this.readOnly,
    required this.onAddTask,
    required this.onEditTask,
    required this.onToggleTask,
    required this.onDeleteTask,
  });

  final String caseId;
  final bool readOnly;
  final VoidCallback onAddTask;
  final ValueChanged<CaseTask> onEditTask;
  final ValueChanged<CaseTask> onToggleTask;
  final ValueChanged<CaseTask> onDeleteTask;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(caseTasksStreamProvider(caseId));

    return tasksAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: HomeColors.burgundy,
        ),
      ),
      error: (_, _) => const Center(
        child: Text(
          'Vazifalarni yuklab bo\'lmadi.',
          style: TextStyle(color: HomeColors.mutedText),
        ),
      ),
      data: (tasks) {
        if (tasks.isEmpty) {
          return _TasksEmptyState(
            readOnly: readOnly,
            onAddTask: onAddTask,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: tasks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final task = tasks[index];
            return _TaskCard(
              task: task,
              readOnly: readOnly,
              onToggle: () => onToggleTask(task),
              onEdit: () => onEditTask(task),
              onDelete: () => onDeleteTask(task),
            );
          },
        );
      },
    );
  }
}

class _TasksEmptyState extends StatelessWidget {
  const _TasksEmptyState({required this.readOnly, required this.onAddTask});

  final bool readOnly;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF1565C0).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.checklist_rounded,
                size: 34,
                color: Color(0xFF1565C0),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Vazifalar mavjud emas.',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: HomeColors.titleText,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ish bo\'yicha ichki vazifalarni shu yerda boshqaring.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: HomeColors.mutedText),
            ),
            if (!readOnly) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onAddTask,
                style: FilledButton.styleFrom(
                  backgroundColor: HomeColors.burgundy,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Vazifa qo\'shish'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.readOnly,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final CaseTask task;
  final bool readOnly;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final priorityColor = CaseTaskPriority.colorFor(task.priority);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: readOnly ? null : onToggle,
            child: Container(
              width: 24,
              height: 24,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: task.isDone
                    ? const Color(0xFF2E7D32)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: task.isDone
                      ? const Color(0xFF2E7D32)
                      : HomeColors.mutedText.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: task.isDone
                  ? const Icon(Icons.check_rounded,
                      size: 16, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: task.isDone
                        ? HomeColors.mutedText
                        : HomeColors.titleText,
                    decoration:
                        task.isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    task.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: HomeColors.mutedText,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: priorityColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        CaseTaskPriority.labelFor(task.priority),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: priorityColor,
                        ),
                      ),
                    ),
                    if (task.deadline != null) ...[
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.event_outlined,
                        size: 13,
                        color: HomeColors.mutedText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        CabinetFormatters.formatDate(task.deadline!),
                        style: const TextStyle(
                          fontSize: 12,
                          color: HomeColors.mutedText,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (!readOnly)
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert_rounded,
                size: 18,
                color: HomeColors.mutedText,
              ),
              padding: EdgeInsets.zero,
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Tahrirlash')),
                PopupMenuItem(value: 'delete', child: Text('O\'chirish')),
              ],
            ),
        ],
      ),
    );
  }
}

/// Return value of the task editor bottom sheet.
class _TaskDraft {
  const _TaskDraft({
    required this.title,
    required this.description,
    required this.deadline,
    required this.priority,
  });

  final String title;
  final String description;
  final DateTime? deadline;
  final String priority;
}

class _TaskEditorSheet extends StatefulWidget {
  const _TaskEditorSheet({this.task});

  final CaseTask? task;

  @override
  State<_TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<_TaskEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  final _formKey = GlobalKey<FormState>();
  DateTime? _deadline;
  late String _priority;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _descriptionController =
        TextEditingController(text: widget.task?.description ?? '');
    _deadline = widget.task?.deadline;
    _priority = widget.task?.priority ?? CaseTaskPriority.medium;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() => _deadline = picked);
    }
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(
      _TaskDraft(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        deadline: _deadline,
        priority: _priority,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.task != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: HomeColors.cardSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: HomeColors.mutedText.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isEditing ? 'Vazifani tahrirlash' : 'Yangi vazifa',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: HomeColors.titleText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _FieldLabel('Sarlavha'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    decoration: _fieldDecoration('Masalan: Da\'vo arizasini tayyorlash'),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Sarlavhani kiriting';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Tavsif'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _descriptionController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: _fieldDecoration('Qo\'shimcha izoh (ixtiyoriy)'),
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Muhimlik darajasi'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final p in CaseTaskPriority.values) ...[
                        _PriorityChip(
                          label: CaseTaskPriority.labelFor(p),
                          color: CaseTaskPriority.colorFor(p),
                          selected: _priority == p,
                          onTap: () => setState(() => _priority = p),
                        ),
                        if (p != CaseTaskPriority.values.last)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Muddat'),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _pickDeadline,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: HomeColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_outlined,
                            size: 18,
                            color: HomeColors.burgundy,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _deadline == null
                                ? 'Muddatni tanlang (ixtiyoriy)'
                                : CabinetFormatters.formatDate(_deadline!),
                            style: TextStyle(
                              fontSize: 14,
                              color: _deadline == null
                                  ? HomeColors.mutedText
                                  : HomeColors.titleText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          if (_deadline != null)
                            GestureDetector(
                              onTap: () => setState(() => _deadline = null),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: HomeColors.mutedText,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeColors.burgundy,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(isEditing ? 'Saqlash' : 'Qo\'shish'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.14)
                : HomeColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? color : HomeColors.mutedText,
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: HomeColors.titleText,
      ),
    );
  }
}

InputDecoration _fieldDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: HomeColors.mutedText, fontSize: 14),
    filled: true,
    fillColor: HomeColors.background,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: HomeColors.burgundy, width: 1.4),
    ),
  );
}

// ---------------------------------------------------------------------------
// Quick actions footer
// ---------------------------------------------------------------------------

class _QuickActionsFooter extends StatelessWidget {
  const _QuickActionsFooter({
    required this.onAddTask,
    required this.onSendDocument,
    required this.onAddNote,
    required this.onCall,
    required this.onMore,
  });

  final VoidCallback onAddTask;
  final VoidCallback onSendDocument;
  final VoidCallback onAddNote;
  final VoidCallback onCall;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        border: Border(
          top: BorderSide(color: HomeColors.burgundy.withValues(alpha: 0.08)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              _QuickActionCell(
                icon: Icons.playlist_add_check_rounded,
                label: 'Vazifa qo\'shish',
                color: const Color(0xFF7B1FA2),
                onTap: onAddTask,
              ),
              _QuickActionCell(
                icon: Icons.description_rounded,
                label: 'Hujjat yuborish',
                color: const Color(0xFF2E7D32),
                onTap: onSendDocument,
              ),
              _QuickActionCell(
                icon: Icons.event_note_rounded,
                label: 'Eslatma qo\'shish',
                color: const Color(0xFFEF9A00),
                onTap: onAddNote,
              ),
              _QuickActionCell(
                icon: Icons.call_rounded,
                label: 'Qo\'ng\'iroq qilish',
                color: const Color(0xFFC62828),
                onTap: onCall,
              ),
              _QuickActionCell(
                icon: Icons.more_horiz_rounded,
                label: 'Boshqa',
                color: HomeColors.mutedText,
                onTap: onMore,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionCell extends StatelessWidget {
  const _QuickActionCell({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: HomeColors.titleText,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Timeline tab (realtime: case doc + tasks + payments)
// ---------------------------------------------------------------------------

class _TimelineTab extends ConsumerWidget {
  const _TimelineTab({required this.legalCase});

  final LegalCase legalCase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks =
        ref.watch(caseTasksStreamProvider(legalCase.id)).asData?.value ??
            const <CaseTask>[];
    final payments =
        ref.watch(casePaymentsStreamProvider(legalCase.id)).asData?.value ??
            const <CasePayment>[];

    final createdDate = legalCase.createdAt ?? legalCase.updatedAt;
    final events = <_TimelineEvent>[
      _TimelineEvent(
        title: 'Ish yaratildi',
        subtitle: legalCase.title,
        date: createdDate,
      ),
      if (legalCase.lawyerName.isNotEmpty)
        _TimelineEvent(
          title: 'Advokat ishni qabul qildi',
          subtitle: legalCase.lawyerName,
          date: createdDate,
        ),
      if (legalCase.files.isNotEmpty)
        _TimelineEvent(
          title: 'Hujjatlar yuklandi',
          subtitle: '${legalCase.files.length} ta hujjat',
          date: legalCase.updatedAt,
        ),
      for (final task in tasks) ...[
        _TimelineEvent(
          title: 'Vazifa yaratildi',
          subtitle: task.title,
          date: task.createdAt ?? createdDate,
        ),
        if (task.isDone && task.completedAt != null)
          _TimelineEvent(
            title: 'Vazifa bajarildi',
            subtitle: task.title,
            date: task.completedAt!,
          ),
      ],
      for (final payment in payments)
        _TimelineEvent(
          title: payment.createdBy == 'lawyer'
              ? 'To\'lov talabi yaratildi'
              : 'To\'lov qabul qilindi',
          subtitle: [
            CabinetFormatters.formatAmount(payment.amount),
            if (payment.serviceName.trim().isNotEmpty) payment.serviceName.trim(),
            if (payment.createdBy == 'lawyer' && legalCase.lawyerName.isNotEmpty)
              legalCase.lawyerName,
          ].join(' • '),
          date: payment.createdAt ?? legalCase.updatedAt,
        ),
      if (payments.isEmpty && legalCase.paymentPaidAt != null)
        _TimelineEvent(
          title: 'To\'lov amalga oshirildi',
          subtitle: legalCase.paymentAmount != null
              ? CabinetFormatters.formatAmount(legalCase.paymentAmount!)
              : '',
          date: legalCase.paymentPaidAt!,
        ),
      if (legalCase.closedAt != null || legalCase.completedAt != null)
        _TimelineEvent(
          title: 'Ish yakunlandi',
          subtitle: '',
          date: legalCase.closedAt ?? legalCase.completedAt!,
        ),
    ];

    events.sort((a, b) => b.date.compareTo(a.date));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      itemCount: events.length,
      itemBuilder: (context, index) {
        return _TimelineItem(
          event: events[index],
          isLast: index == events.length - 1,
        );
      },
    );
  }
}

class _TimelineEvent {
  const _TimelineEvent({
    required this.title,
    required this.subtitle,
    required this.date,
  });

  final String title;
  final String subtitle;
  final DateTime date;
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.event, required this.isLast});

  final _TimelineEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: HomeColors.burgundy,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: HomeColors.burgundy.withValues(alpha: 0.16),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.titleText,
                    ),
                  ),
                  if (event.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      event.subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: HomeColors.mutedText,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    CabinetFormatters.formatDateTime(event.date),
                    style: const TextStyle(
                      fontSize: 11,
                      color: HomeColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Documents tab
// ---------------------------------------------------------------------------

class _DocumentsTab extends StatelessWidget {
  const _DocumentsTab({
    required this.files,
    required this.canManage,
    required this.onOpenFile,
    required this.onDelete,
  });

  final List<CaseFile> files;
  final bool canManage;
  final ValueChanged<String> onOpenFile;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) {
      return const Center(
        child: Text(
          'Hujjat biriktirilmagan.',
          style: TextStyle(
            fontSize: 14,
            color: HomeColors.mutedText,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: files.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final file = files[index];
        return Material(
          color: HomeColors.cardSurface,
          borderRadius: BorderRadius.circular(14),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            leading: Icon(
              Icons.description_outlined,
              color: HomeColors.burgundy.withValues(alpha: 0.85),
            ),
            title: Text(
              file.fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              CabinetFormatters.formatFileSize(file.fileSize),
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (file.downloadUrl.isNotEmpty)
                  IconButton(
                    onPressed: () => onOpenFile(file.downloadUrl),
                    icon: const Icon(Icons.open_in_new_rounded, size: 20),
                  ),
                if (canManage)
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: HomeColors.mutedText,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Info tab
// ---------------------------------------------------------------------------

class _InfoTab extends StatelessWidget {
  const _InfoTab({required this.legalCase});

  final LegalCase legalCase;

  @override
  Widget build(BuildContext context) {
    final createdDate = legalCase.createdAt ?? legalCase.updatedAt;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _WorkspaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle('Mijoz ma\'lumotlari'),
              const SizedBox(height: 12),
              _InfoRow(label: 'Ism', value: legalCase.clientName),
              _InfoRow(
                label: 'Telefon',
                value: legalCase.clientPhone,
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _WorkspaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle('Advokat ma\'lumotlari'),
              const SizedBox(height: 12),
              _InfoRow(
                label: 'Ism',
                value:
                    legalCase.lawyerName.isNotEmpty ? legalCase.lawyerName : '—',
              ),
              _InfoRow(
                label: 'Telefon',
                value: legalCase.lawyerPhone,
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _WorkspaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle('Ish ma\'lumotlari'),
              const SizedBox(height: 12),
              _InfoRow(label: 'Sarlavha', value: legalCase.title),
              _InfoRow(label: 'Kategoriya', value: legalCase.category),
              _InfoRow(
                label: 'Holat',
                value: CaseStatus.labelFor(legalCase.status),
              ),
              if (legalCase.budget != null)
                _InfoRow(
                  label: 'Byudjet',
                  value: CabinetFormatters.formatAmount(legalCase.budget!),
                ),
              if (legalCase.agreedPrice != null)
                _InfoRow(
                  label: 'Kelishilgan narx',
                  value: CabinetFormatters.formatAmount(legalCase.agreedPrice!),
                ),
              _InfoRow(
                label: 'To\'lov holati',
                value: _paymentStatusLabel(legalCase.paymentStatus),
              ),
              _InfoRow(
                label: 'Yaratilgan',
                value: CabinetFormatters.formatDateTime(createdDate),
              ),
              _InfoRow(
                label: 'Yangilangan',
                value: CabinetFormatters.formatDateTime(legalCase.updatedAt),
                isLast: legalCase.closedAt == null,
              ),
              if (legalCase.closedAt != null)
                _InfoRow(
                  label: 'Yopilgan sana',
                  value: CabinetFormatters.formatDateTime(legalCase.closedAt!),
                  isLast: true,
                ),
            ],
          ),
        ),
        if (legalCase.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          _WorkspaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _CardTitle('Tavsif'),
                const SizedBox(height: 8),
                Text(
                  legalCase.description,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: HomeColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: HomeColors.titleText,
      ),
    );
  }
}

String _paymentStatusLabel(String status) {
  switch (status) {
    case PaymentStatus.requested:
      return 'To\'lov talab qilingan';
    case PaymentStatus.paid:
      return 'To\'landi';
    case PaymentStatus.pending:
    default:
      return 'Kutilmoqda';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: HomeColors.mutedText,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '—',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: HomeColors.titleText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

String _groupThousands(double amount) {
  final rounded = amount.round();
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
