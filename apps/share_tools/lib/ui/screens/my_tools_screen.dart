import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_tools_ui/share_tools_ui.dart';

import '../../state/auth_controller.dart';
import '../../state/tools_controller.dart';
import 'add_edit_tool_screen.dart';
import 'tool_detail_screen.dart';

class MyToolsScreen extends StatelessWidget {
  const MyToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthController>().profile;
    final toolsCtrl = context.watch<ToolsController>();
    final myTools = toolsCtrl.myTools;

    Future<void> refresh() async {
      if (profile == null) return;
      await toolsCtrl.loadMyTools(profile.id);
    }

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width >= 980
              ? 3
              : width >= 620
                  ? 2
                  : 1;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'My Shared Tools',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Visible to neighbors in ${profile?.neighborhood ?? 'your area'}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (toolsCtrl.loadingMine && myTools.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (myTools.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateView(
                      icon: Icons.home_repair_service_outlined,
                      title: 'Your shed is empty',
                      subtitle:
                          'Upload a drill, ladder, hedge trimmer, or any tool you are happy to lend neighbors.',
                      actionLabel: 'Add Your First Tool',
                      onAction: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AddEditToolScreen(),
                          ),
                        );
                      },
                    ),
                  )
                else if (crossAxisCount == 1)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
                    sliver: SliverList.separated(
                      itemCount: myTools.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final tool = myTools[index];
                        return ToolCard(
                          tool: tool,
                          isOwner: true,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ToolDetailScreen(toolId: tool.id),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 48),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        mainAxisExtent: 300,
                      ),
                      itemCount: myTools.length,
                      itemBuilder: (context, index) {
                        final tool = myTools[index];
                        return ToolCard(
                          tool: tool,
                          isOwner: true,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ToolDetailScreen(toolId: tool.id),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
