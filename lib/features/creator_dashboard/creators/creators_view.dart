import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'creators_controller.dart';
import 'creator_details_view.dart';

class CreatorsView extends GetView<CreatorsController> {
  const CreatorsView({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensure controller is registered
    final ctrl = Get.isRegistered<CreatorsController>()
        ? Get.find<CreatorsController>()
        : Get.put(CreatorsController());

    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Title & State Filter Dropdown Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Creators',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Obx(
                        () => Text(
                          '${ctrl.displayed.length} creators available',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Dedicated State Filter Button
                  Obx(() {
                    final isFiltered = ctrl.selectedState.value != 'All';
                    return InkWell(
                      onTap: () => _showStateFilterBottomSheet(context, ctrl),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isFiltered
                              ? const Color(0xFFFF58D6).withOpacity(0.2)
                              : Colors.white12,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isFiltered
                                ? const Color(0xFFFF58D6)
                                : Colors.white24,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on,
                              color: isFiltered
                                  ? const Color(0xFFFF58D6)
                                  : Colors.white70,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isFiltered
                                  ? ctrl.selectedState.value
                                  : 'State Filter',
                              style: TextStyle(
                                color: isFiltered
                                    ? const Color(0xFFFF58D6)
                                    : Colors.white,
                                fontWeight: isFiltered
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: isFiltered
                                  ? const Color(0xFFFF58D6)
                                  : Colors.white70,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 14),

              // State Filter Label & Horizontal State Chips
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.filter_list,
                        color: Color(0xFFFF58D6),
                        size: 16,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Filter by State:',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Obx(() {
                    if (ctrl.selectedState.value == 'All')
                      return const SizedBox.shrink();
                    return GestureDetector(
                      onTap: () => ctrl.clearStateFilter(),
                      child: const Text(
                        'Clear filter',
                        style: TextStyle(
                          color: Color(0xFFFF58D6),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 8),

              // Horizontal State Filter Chips with Creator Counts
              Obx(() {
                final states = ctrl.availableStates;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: states.map((state) {
                      final isSelected = ctrl.selectedState.value == state;
                      final count = ctrl.getCountForState(state);
                      final label = state == 'All' ? 'All States' : state;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: GestureDetector(
                          onTap: () => ctrl.selectState(state),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFFF58D6)
                                  : Colors.white12,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFFF58D6)
                                    : Colors.white10,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (state != 'All') ...[
                                  Icon(
                                    Icons.location_on,
                                    size: 14,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white70,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white70,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white.withOpacity(0.25)
                                        : Colors.black26,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$count',
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.white70,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              }),
              const SizedBox(height: 12),

              // Active State Indicator Pill (if state is selected)
              Obx(() {
                if (ctrl.selectedState.value == 'All')
                  return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF58D6).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFFF58D6).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFFFF58D6),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Showing creators from "${ctrl.selectedState.value}" (${ctrl.displayed.length})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => ctrl.clearStateFilter(),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white70,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              // Creators Grid
              Expanded(
                child: Obx(() {
                  if (ctrl.isLoading.value && ctrl.creators.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFFF58D6),
                      ),
                    );
                  }

                  if (ctrl.errorMessage.value.isNotEmpty &&
                      ctrl.creators.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.white54,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              ctrl.errorMessage.value,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: () => ctrl.fetchCreators(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF58D6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: const Text(
                              'Retry',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final list = ctrl.displayed;

                  if (list.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.location_off_outlined,
                            color: Colors.white24,
                            size: 52,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No creators found in "${ctrl.selectedState.value}"',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: () => ctrl.clearStateFilter(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF58D6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: const Text(
                              'Show All States',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: const Color(0xFFFF58D6),
                    backgroundColor: const Color(0xFF1F1834),
                    onRefresh: () => ctrl.fetchCreators(),
                    child: GridView.builder(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final c = list[index];
                        final hasPhoto =
                            c['profile_photo'] != null &&
                            c['profile_photo'].toString().trim().isNotEmpty &&
                            c['profile_photo'].toString().startsWith('http');
                        final initial = (c['display_name'] ?? 'C')
                            .toString()
                            .substring(0, 1)
                            .toUpperCase();
                        final isOnline =
                            c['online'] == true ||
                            c['status']?.toString().toLowerCase() == 'active';
                        final state = (c['state'] ?? 'India').toString();
                        final gender = (c['gender'] ?? '').toString();

                        final creatorMap = {
                          'id': (c['id'] ?? '').toString(),
                          'user_id': (c['id'] ?? '').toString(),
                          'name': (c['display_name'] ?? c['name'] ?? 'Creator')
                              .toString(),
                          'display_name':
                              (c['display_name'] ?? c['name'] ?? 'Creator')
                                  .toString(),
                          'image': (c['profile_photo'] ?? '').toString(),
                          'profile_photo': (c['profile_photo'] ?? '')
                              .toString(),
                          'state': state,
                          'gender': gender,
                          'email': (c['email'] ?? '').toString(),
                          'phone': (c['phone'] ?? '').toString(),
                          'status': (c['status'] ?? 'Active').toString(),
                          'online': isOnline.toString(),
                          'created_at': (c['created_at'] ?? '').toString(),
                          'rating': (c['rating'] ?? '5.0').toString(),
                          'price': (c['price'] ?? '5 coins/min').toString(),
                        };

                        return GestureDetector(
                          onTap: () => Get.to(
                            () => CreatorDetailsView(
                              creator: creatorMap,
                              userId: c['id'],
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Stack(
                              children: [
                                // Background Photo or Avatar
                                Positioned.fill(
                                  child: hasPhoto
                                      ? Image.network(
                                          c['profile_photo'],
                                          fit: BoxFit.cover,
                                          loadingBuilder:
                                              (
                                                context,
                                                child,
                                                loadingProgress,
                                              ) {
                                                if (loadingProgress == null)
                                                  return child;
                                                return Container(
                                                  color: const Color(
                                                    0xFF1F1834,
                                                  ),
                                                  child: const Center(
                                                    child: SizedBox(
                                                      width: 20,
                                                      height: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            color: Color(
                                                              0xFFFF58D6,
                                                            ),
                                                          ),
                                                    ),
                                                  ),
                                                );
                                              },
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  _buildFallbackAvatar(initial),
                                        )
                                      : _buildFallbackAvatar(initial),
                                ),

                                // Top Right: Online Status Beacon
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: isOnline
                                          ? const Color(0xFF00E676)
                                          : Colors.grey,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                      boxShadow: isOnline
                                          ? [
                                              BoxShadow(
                                                color: const Color(
                                                  0xFF00E676,
                                                ).withOpacity(0.6),
                                                blurRadius: 6,
                                                spreadRadius: 1,
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                ),

                                // Top Left: Gender Chip (if available)
                                if (gender.isNotEmpty)
                                  Positioned(
                                    top: 10,
                                    left: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.55),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: Colors.white24,
                                          width: 0.5,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            gender.toLowerCase() == 'female'
                                                ? Icons.female_rounded
                                                : Icons.male_rounded,
                                            size: 13,
                                            color:
                                                gender.toLowerCase() == 'female'
                                                ? const Color(0xFFFF58D6)
                                                : Colors.lightBlueAccent,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            gender,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                // Bottom Info Gradient Overlay
                                Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withOpacity(0.92),
                                          Colors.black.withOpacity(0.6),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c['display_name'] ?? 'Creator',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Flexible(
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons.location_on,
                                                    color: Color(0xFFFF58D6),
                                                    size: 13,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Flexible(
                                                    child: Text(
                                                      state,
                                                      style: const TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 12,
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isOnline
                                                    ? const Color(
                                                        0xFF00E676,
                                                      ).withOpacity(0.18)
                                                    : Colors.white10,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: isOnline
                                                      ? const Color(0xFF00E676)
                                                      : Colors.white24,
                                                  width: 0.5,
                                                ),
                                              ),
                                              child: Text(
                                                c['status'] ??
                                                    (isOnline
                                                        ? 'Active'
                                                        : 'Offline'),
                                                style: TextStyle(
                                                  color: isOnline
                                                      ? const Color(0xFF00E676)
                                                      : Colors.white60,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackAvatar(String initial) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF351B5A), Color(0xFF1E1035)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFF8D32F0), Color(0xFFFF58D6)],
            ),
          ),
          child: Center(
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// State Filter Bottom Sheet with search and full state list
  void _showStateFilterBottomSheet(
    BuildContext context,
    CreatorsController ctrl,
  ) {
    final searchCtrl = TextEditingController();
    final filterText = ''.obs;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1F1834),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.7,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Modal Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Modal Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: Color(0xFFFF58D6),
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Select State',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Search State Input Field
                TextField(
                  controller: searchCtrl,
                  style: const TextStyle(color: Colors.white),
                  onChanged: (val) =>
                      filterText.value = val.trim().toLowerCase(),
                  decoration: InputDecoration(
                    hintText: 'Search state (e.g. Tamilnadu, Karnataka)...',
                    hintStyle: const TextStyle(
                      color: Colors.white38,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Colors.white54,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: Colors.white10,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // States List
                Expanded(
                  child: Obx(() {
                    final query = filterText.value;
                    final list = ctrl.availableStates.where((s) {
                      if (query.isEmpty) return true;
                      return s.toLowerCase().contains(query);
                    }).toList();

                    if (list.isEmpty) {
                      return const Center(
                        child: Text(
                          'No matching states found',
                          style: TextStyle(color: Colors.white54, fontSize: 14),
                        ),
                      );
                    }

                    return ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: list.length,
                      separatorBuilder: (_, __) =>
                          const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (context, idx) {
                        final state = list[idx];
                        final isSelected = ctrl.selectedState.value == state;
                        final count = ctrl.getCountForState(state);
                        final label = state == 'All'
                            ? 'All States (Show All)'
                            : state;

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          onTap: () {
                            ctrl.selectState(state);
                            Navigator.pop(ctx);
                          },
                          leading: Icon(
                            state == 'All'
                                ? Icons.public
                                : Icons.location_on_outlined,
                            color: isSelected
                                ? const Color(0xFFFF58D6)
                                : Colors.white60,
                          ),
                          title: Text(
                            label,
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.white70,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 15,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFFF58D6).withOpacity(0.2)
                                      : Colors.white10,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$count creators',
                                  style: TextStyle(
                                    color: isSelected
                                        ? const Color(0xFFFF58D6)
                                        : Colors.white60,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFFFF58D6),
                                  size: 20,
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  }),
                ),

                const SizedBox(height: 12),

                // Reset All States Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      ctrl.clearStateFilter();
                      Navigator.pop(ctx);
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Reset to All States',
                      style: TextStyle(color: Colors.white),
                    ),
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
