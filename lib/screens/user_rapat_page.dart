import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/services/rapat_service.dart';
import '../models/rapat_model.dart';
import 'user_rapat_detail_page.dart';

class UserRapatPage extends StatefulWidget {
  const UserRapatPage({super.key});

  @override
  State<UserRapatPage> createState() => _UserRapatPageState();
}

class _UserRapatPageState extends State<UserRapatPage>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _bounceController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _bounceAnimation;
  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _bounceAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.elasticOut),
    );

    _fadeController.forward();
    _bounceController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: const Color(0xFFF59E0B),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF59E0B),
                Color(0xFFD97706),
                Color(0xFFF59E0B),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
          child: Stack(
            children: [
              // Decorative circles
              Positioned(
                top: -50,
                right: -30,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.1),
                  ),
                ),
              ),
              Positioned(
                top: 20,
                right: 40,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05),
                  ),
                ),
              ),
              // Animated floating elements
              Positioned(
                top: 60,
                left: 30,
                child: AnimatedBuilder(
                  animation: _bounceAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, -10 * _bounceAnimation.value),
                      child: Icon(
                        Icons.event_outlined,
                        color: Colors.white.withOpacity(0.2),
                        size: 20,
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 40,
                right: 80,
                child: AnimatedBuilder(
                  animation: _bounceAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, 8 * _bounceAnimation.value),
                      child: Icon(
                        Icons.schedule_outlined,
                        color: Colors.white.withOpacity(0.15),
                        size: 16,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 64, bottom: 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.event_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Jadwal Rapat',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
      leading: IconButton(
        icon: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
        onPressed: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Filter Chips
          Container(
            height: 45,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildFilterChip('Semua', Icons.apps_rounded),
                _buildFilterChip('Hari Ini', Icons.today_rounded),
                _buildFilterChip('Minggu Ini', Icons.date_range_rounded),
                _buildFilterChip('Bisa Absen', Icons.qr_code_scanner_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String filter, IconData icon) {
    final isSelected = _selectedFilter == filter;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        child: FilterChip(
          avatar: Icon(
            icon,
            size: 18,
            color: isSelected ? Colors.white : const Color(0xFFF59E0B),
          ),
          label: Text(
            filter,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFFF59E0B),
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 14,
            ),
          ),
          selected: isSelected,
          onSelected: (selected) {
            setState(() => _selectedFilter = filter);
          },
          backgroundColor: Colors.white,
          selectedColor: const Color(0xFFF59E0B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
            side: BorderSide(
              color: isSelected
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFFE5E7EB),
              width: isSelected ? 2 : 1,
            ),
          ),
          elevation: isSelected ? 4 : 0,
          pressElevation: 2,
          shadowColor: const Color(0xFFF59E0B).withOpacity(0.3),
        ),
      ),
    );
  }

  List<Rapat> _filterRapat(List<Rapat> rapatList) {
    final now = DateTime.now();

    switch (_selectedFilter) {
      case 'Hari Ini':
        return rapatList.where((rapat) {
          return DateFormat('yyyy-MM-dd').format(rapat.tanggal) ==
              DateFormat('yyyy-MM-dd').format(now);
        }).toList();
      case 'Minggu Ini':
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 6));
        return rapatList.where((rapat) {
          return rapat.tanggal
                  .isAfter(startOfWeek.subtract(const Duration(days: 1))) &&
              rapat.tanggal.isBefore(endOfWeek.add(const Duration(days: 1)));
        }).toList();
      case 'Bisa Absen':
        return rapatList.where((rapat) {
          final bisaAbsen = rapat.qrCodeActiveTime != null &&
              now.isAfter(rapat.qrCodeActiveTime!) &&
              now.isBefore(rapat.tanggal.add(const Duration(hours: 1)));
          return bisaAbsen;
        }).toList();
      default:
        return rapatList;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBar(context),
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  _buildFilterSection(),
                  _buildRapatList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRapatList() {
    return StreamBuilder<List<Rapat>>(
      stream: Provider.of<RapatService>(context).getUpcomingRapat(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFFEF4444).withOpacity(0.1),
                          const Color(0xFFDC2626).withOpacity(0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.error_outline_rounded,
                      size: 50,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Oops! Terjadi Kesalahan',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF6B7280),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: List.generate(
                3,
                (index) => TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: 600 + (index * 200)),
                  tween: Tween(begin: 0.0, end: 1.0),
                  curve: Curves.easeInOut,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 20 * (1 - value)),
                        child: _buildShimmerCard(),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        }

        final rapatList = snapshot.data ?? [];
        final filteredList = _filterRapat(rapatList);

        if (filteredList.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Column(
                children: [
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFFF59E0B).withOpacity(0.1),
                          const Color(0xFFD97706).withOpacity(0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.event_busy_rounded,
                      size: 70,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'Tidak ada rapat dijadwalkan',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada rapat yang sesuai dengan\nfilter yang dipilih',
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFF6B7280),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredList.length,
            itemBuilder: (context, index) {
              final rapat = filteredList[index];
              return TweenAnimationBuilder<double>(
                duration: Duration(milliseconds: 400 + (index * 150)),
                tween: Tween(begin: 0.0, end: 1.0),
                curve: Curves.easeOutBack,
                builder: (context, value, child) {
                  final clampedValue = value.clamp(0.0, 1.0);
                  return Transform.translate(
                    offset: Offset(
                        30 * (1 - clampedValue), 20 * (1 - clampedValue)),
                    child: Opacity(
                      opacity: clampedValue,
                      child: Transform.scale(
                        scale: 0.8 + (0.2 * clampedValue),
                        child: child,
                      ),
                    ),
                  );
                },
                child: _buildRapatCard(rapat),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildShimmerCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildShimmerContainer(56, 56, 16),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildShimmerContainer(double.infinity, 20, 4),
                    const SizedBox(height: 8),
                    _buildShimmerContainer(120, 16, 4),
                  ],
                ),
              ),
              _buildShimmerContainer(80, 28, 14),
            ],
          ),
          const SizedBox(height: 20),
          _buildShimmerContainer(double.infinity, 60, 12),
        ],
      ),
    );
  }

  Widget _buildShimmerContainer(double width, double height, double radius) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1.0, -0.3),
          end: Alignment(1.0, 0.3),
          colors: [
            Colors.grey[300]!,
            Colors.grey[100]!,
            Colors.grey[300]!,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _buildRapatCard(Rapat rapat) {
    final now = DateTime.now();
    final isSelesai = now.isAfter(rapat.tanggal.add(const Duration(hours: 1)));
    final bisaAbsen = rapat.qrCodeActiveTime != null &&
        now.isAfter(rapat.qrCodeActiveTime!) &&
        now.isBefore(rapat.tanggal.add(const Duration(hours: 1)));

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (isSelesai) {
      statusColor = const Color(0xFF9CA3AF);
      statusText = 'Selesai';
      statusIcon = Icons.event_available_rounded;
    } else if (bisaAbsen) {
      statusColor = const Color(0xFF059669);
      statusText = 'Bisa Absen';
      statusIcon = Icons.qr_code_scanner_rounded;
    } else if (rapat.tanggal.isBefore(now)) {
      statusColor = const Color(0xFFF59E0B);
      statusText = 'Berlangsung';
      statusIcon = Icons.access_time_rounded;
    } else {
      statusColor = const Color(0xFFD97706);
      statusText = 'Dijadwalkan';
      statusIcon = Icons.schedule_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                Colors.white.withOpacity(0.95),
              ],
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      UserRapatDetailPage(rapat: rapat),
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) {
                    const begin = Offset(1.0, 0.0);
                    const end = Offset.zero;
                    const curve = Curves.easeInOutCubic;

                    var tween = Tween(begin: begin, end: end).chain(
                      CurveTween(curve: curve),
                    );

                    return SlideTransition(
                      position: animation.drive(tween),
                      child: child,
                    );
                  },
                  transitionDuration: const Duration(milliseconds: 300),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header dengan judul dan status
                  Row(
                    children: [
                      Hero(
                        tag: 'rapat_${rapat.id}',
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                statusColor,
                                statusColor.withOpacity(0.8),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: statusColor.withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            statusIcon,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rapat.judul,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1F2937),
                                letterSpacing: -0.5,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    statusColor,
                                    statusColor.withOpacity(0.8),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: statusColor.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    statusIcon,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    statusText,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Deskripsi
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: statusColor.withOpacity(0.1),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      rapat.deskripsi,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF4B5563),
                        height: 1.6,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Info Detail
                  Column(
                    children: [
                      _buildDetailRow(
                        icon: Icons.schedule_rounded,
                        label: 'Tanggal & Waktu',
                        value: DateFormat('EEEE, dd MMMM yyyy HH:mm', 'id')
                            .format(rapat.tanggal),
                        color: const Color(0xFFF59E0B),
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        icon: Icons.location_on_rounded,
                        label: 'Lokasi',
                        value: rapat.lokasi,
                        color: const Color(0xFFD97706),
                      ),
                      if (rapat.linkOnline != null) ...[
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          icon: Icons.link_rounded,
                          label: 'Link Online',
                          value: 'Join Meeting',
                          color: const Color(0xFFF97316),
                          isLink: true,
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        icon: Icons.person_rounded,
                        label: 'Dibuat oleh',
                        value: rapat.createdBy,
                        color: const Color(0xFFEA580C),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    bool isLink = false,
  }) {
    final detailColors = {
      'schedule': const Color(0xFFF59E0B),
      'location': const Color(0xFFD97706),
      'link': const Color(0xFFF97316),
      'person': const Color(0xFFEA580C),
    };

    Color finalColor;
    switch (icon) {
      case Icons.schedule_rounded:
        finalColor = detailColors['schedule']!;
        break;
      case Icons.location_on_rounded:
        finalColor = detailColors['location']!;
        break;
      case Icons.link_rounded:
        finalColor = detailColors['link']!;
        break;
      case Icons.person_rounded:
        finalColor = detailColors['person']!;
        break;
      default:
        finalColor = color;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: finalColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: finalColor,
            size: 16,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              InkWell(
                onTap: isLink
                    ? () {
                        // TODO: Implement open meeting link
                      }
                    : null,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    color: isLink ? finalColor : const Color(0xFF1F2937),
                    fontWeight: FontWeight.w600,
                    decoration: isLink ? TextDecoration.underline : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
