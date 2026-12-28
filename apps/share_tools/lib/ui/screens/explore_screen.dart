import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_tools_core/share_tools_core.dart';
import 'package:share_tools_ui/share_tools_ui.dart';

import '../../state/auth_controller.dart';
import '../../state/tools_controller.dart';
import 'add_edit_tool_screen.dart';
import 'tool_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final profile = context.read<AuthController>().profile;
    if (profile == null) return;
    await context
        .read<ToolsController>()
        .loadNeighborhoodTools(profile.neighborhoodNormalized);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final toolsCtrl = context.watch<ToolsController>();
    final profile = auth.profile;
    final filtered = toolsCtrl.filteredNeighborhoodTools;

    final categories = ['All', ...ToolConstants.categories];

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
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    profile?.neighborhood ?? 'Neighborhood',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            FilterChip(
                              label: const Text('Available only'),
                              selected: toolsCtrl.availableOnly,
                              onSelected: toolsCtrl.setAvailableOnly,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Neighbor Tool Shed',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _searchController,
                          onChanged: toolsCtrl.setSearchQuery,
                          decoration: InputDecoration(
                            hintText: 'Search drills, ladders, mowers...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: toolsCtrl.searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      _searchController.clear();
                                      toolsCtrl.setSearchQuery('');
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 48,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final selected = toolsCtrl.selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: selected,
                          onSelected: (_) => toolsCtrl.setSelectedCategory(cat),
                        );
                      },
                    ),
                  ),
                ),
                if (toolsCtrl.error != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          toolsCtrl.error!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (toolsCtrl.loadingFeed && toolsCtrl.neighborhoodTools.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateView(
                      icon: Icons.handyman_outlined,
                      title: toolsCtrl.neighborhoodTools.isEmpty
                          ? 'No tools shared yet'
                          : 'No matching tools',
                      subtitle: toolsCtrl.neighborhoodTools.isEmpty
                          ? 'Be the first in ${profile?.neighborhood ?? 'your neighborhood'} to share a household tool with neighbors.'
                          : 'Try clearing your search or category filters.',
                      actionLabel: toolsCtrl.neighborhoodTools.isEmpty
                          ? 'Upload a Tool'
                          : 'Clear Filters',
                      onAction: () {
                        if (toolsCtrl.neighborhoodTools.isEmpty) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AddEditToolScreen(),
                            ),
                          );
                        } else {
                          _searchController.clear();
                          toolsCtrl.clearFilters();
                        }
                      },
                    ),
                  )
                else if (crossAxisCount == 1)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
                    sliver: SliverList.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final tool = filtered[index];
                        return ToolCard(
                          tool: tool,
                          isOwner: tool.ownerId == profile?.id,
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
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 48),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        mainAxisExtent: 300,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final tool = filtered[index];
                        return ToolCard(
                          tool: tool,
                          isOwner: tool.ownerId == profile?.id,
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
