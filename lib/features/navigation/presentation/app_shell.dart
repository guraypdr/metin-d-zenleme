import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../documents/presentation/documents_screen.dart';
import '../../meetings/presentation/meetings_controller.dart';
import '../../meetings/presentation/meetings_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../templates/presentation/template_editor_screen.dart';
import '../../templates/presentation/templates_controller.dart';
import '../../templates/presentation/templates_screen.dart';
import '../domain/app_destination.dart';
import 'app_sidebar.dart';
import 'navigation_controller.dart';

/// Masaüstü uygulama kabuğu: sol menü ve sayfa içeriği.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppDestination? _lastDestination = AppDestination.dashboard;

  @override
  Widget build(BuildContext context) {
    final NavigationController navigation = context
        .watch<NavigationController>();

    if (_lastDestination != navigation.current) {
      _lastDestination = navigation.current;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final AppDestination current = context
            .read<NavigationController>()
            .current;
        if (current == AppDestination.dashboard) {
          context.read<DashboardController>().load();
        } else if (current == AppDestination.templates) {
          context.read<TemplatesController>().load();
        } else if (current == AppDestination.meetings) {
          context.read<MeetingsController>().load();
        }
      });
    }

    final List<Widget> pages = <Widget>[
      const DashboardScreen(),
      const MeetingsScreen(),
      const DocumentsScreen(),
      const TemplatesScreen(),
      if (navigation.current == AppDestination.templateEditor)
        TemplateEditorPage(
          key: ValueKey<String>(
            'editor-${navigation.editorSession}-'
            '${navigation.templateEditorId ?? 'new'}',
          ),
          templateId: navigation.templateEditorId,
        )
      else
        const SizedBox.shrink(),
      const SettingsScreen(),
    ];

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.digit1, control: true):
            navigation.goToDashboard,
        const SingleActivator(LogicalKeyboardKey.digit2, control: true):
            navigation.goToMeetings,
        const SingleActivator(LogicalKeyboardKey.digit3, control: true):
            navigation.goToDocuments,
        const SingleActivator(LogicalKeyboardKey.digit4, control: true):
            navigation.goToTemplates,
        const SingleActivator(LogicalKeyboardKey.digit5, control: true):
            navigation.goToNewTemplate,
        const SingleActivator(LogicalKeyboardKey.digit6, control: true):
            navigation.goToSettings,
        const SingleActivator(LogicalKeyboardKey.comma, control: true):
            navigation.goToSettings,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppSidebar(
                selected: navigation.current,
                onSelected: navigation.goTo,
              ),
              Expanded(
                child: ColoredBox(
                  color: AppColors.background,
                  child: _LazyPageStack(
                    index: navigation.current.index,
                    children: pages,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yalnızca ziyaret edilen sayfaları oluşturan, durumlarını koruyan yığın.
/// Düzenleyici sayfası yalnızca açıkken oluşturulur; böylece ayrılınca
/// oturum ve kaydedilmemiş durum bellekten temizlenir.
class _LazyPageStack extends StatefulWidget {
  const _LazyPageStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_LazyPageStack> createState() => _LazyPageStackState();
}

class _LazyPageStackState extends State<_LazyPageStack> {
  late final Set<int> _loadedIndexes = <int>{widget.index};

  @override
  void didUpdateWidget(covariant _LazyPageStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadedIndexes.add(widget.index);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        for (int i = 0; i < widget.children.length; i++)
          if (_loadedIndexes.contains(i))
            Offstage(
              offstage: i != widget.index,
              child: TickerMode(
                enabled: i == widget.index,
                child: widget.children[i],
              ),
            )
          else
            const SizedBox.shrink(),
      ],
    );
  }
}
