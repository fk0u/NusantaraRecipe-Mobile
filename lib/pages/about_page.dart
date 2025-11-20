import 'package:flutter/material.dart';
import 'package:resep_indonesia/theme.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: creamColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: edge),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: edge),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tentang Aplikasi',
                      style: blackTextStyle.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Nusantara Recipe - Resep Masakan Indonesia',
                      style: greyTextStyle.copyWith(fontSize: 15),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              // App Info Card
              _buildCard(
                child: Column(
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: chiliRed.withAlpha((0.1 * 255).round()),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.restaurant_menu,
                        size: 50,
                        color: chiliRed,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Nusantara Recipe',
                      style: blackTextStyle.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Versi 1.0.0',
                      style: greyTextStyle.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Aplikasi kumpulan resep masakan Indonesia dari Sabang sampai Merauke. Temukan berbagai resep tradisional dan modern yang mudah diikuti.',
                      style: regulerTextStyle.copyWith(fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Features
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fitur Aplikasi',
                      style: blackTextStyle.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    const _FeatureItem(
                      icon: Icons.search,
                      title: 'Pencarian Resep',
                      description: 'Cari resep favoritmu dengan mudah',
                    ),
                    const SizedBox(height: 12),
                    const _FeatureItem(
                      icon: Icons.favorite,
                      title: 'Simpan Favorit',
                      description: 'Tandai dan simpan resep kesukaanmu',
                    ),
                    const SizedBox(height: 12),
                    const _FeatureItem(
                      icon: Icons.filter_list,
                      title: 'Filter Kategori',
                      description: 'Filter berdasarkan kategori dan tingkat kepedasan',
                    ),
                    const SizedBox(height: 12),
                    const _FeatureItem(
                      icon: Icons.info_outline,
                      title: 'Detail Lengkap',
                      description: 'Bahan, langkah, dan informasi nutrisi',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Developer Info
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Developer',
                      style: blackTextStyle.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    const _InfoRow(
                      icon: Icons.person,
                      label: 'Nama',
                      value: 'Al Ghani Desta Setyawan',
                    ),
                    const SizedBox(height: 12),
                    const _InfoRow(
                      icon: Icons.code,
                      label: 'GitHub',
                      value: '@fk0u',
                    ),
                    const SizedBox(height: 12),
                    const _InfoRow(
                      icon: Icons.calendar_today,
                      label: 'Tahun',
                      value: '2025',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Tech Stack
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teknologi yang Digunakan',
                      style: blackTextStyle.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [
                        _TechChip(label: 'Flutter'),
                        _TechChip(label: 'Dart'),
                        _TechChip(label: 'Material Design 3'),
                        _TechChip(label: 'Google Fonts'),
                        _TechChip(label: 'Shared Preferences'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              // Copyright
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: edge),
                  child: Text(
                    '© 2025 Nusantara Recipe\nMade with ❤️ by Al Ghani Desta Setyawan',
                    style: greyTextStyle.copyWith(fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: edge),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: blackColor.withAlpha((0.05 * 255).round()),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

// Stateless Widget untuk Feature Item
class _FeatureItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: greenColor.withAlpha((0.1 * 255).round()),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: greenColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: blackTextStyle.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: greyTextStyle.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Stateless Widget untuk Info Row
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: chiliRed, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: greyTextStyle.copyWith(fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: regulerTextStyle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Stateless Widget untuk Tech Chip
class _TechChip extends StatelessWidget {
  final String label;

  const _TechChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: turmericColor.withAlpha((0.2 * 255).round()),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: regulerTextStyle.copyWith(
          fontSize: 12,
          color: const Color(0xff996300),
        ),
      ),
    );
  }
}
