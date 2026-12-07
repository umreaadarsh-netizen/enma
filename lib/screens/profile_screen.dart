import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/enma_tab.dart';
import '../providers/navigation_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/runs_provider.dart';
import '../services/gpx_backup_service.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import '../widgets/enma_card.dart';
import '../widgets/enma_logo.dart';

/// Profile tab: local athlete name, photo, weight, km/miles toggle, GPX import, and backup export.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _busy = false;

  Future<void> _pickAvatar() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 88,
      );
      if (picked == null) return;

      final docsDir = await getApplicationDocumentsDirectory();
      final destPath = p.join(
        docsDir.path,
        'athlete_avatar_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
      );
      await File(picked.path).copy(destPath);

      await ref.read(profileProvider.notifier).updateProfile(
            photoPath: destPath,
          );
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not update photo: $e', isError: true);
    }
  }

  Future<void> _editProfileDetails(String currentName, double currentWeight) async {
    final nameCtrl = TextEditingController(text: currentName);
    final weightCtrl = TextEditingController(
      text: currentWeight.toStringAsFixed(1),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: EnmaColors.background,
        title: Text('Edit Athlete Profile',
            style: EnmaTypography.headingMedium()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: weightCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Weight (kg)',
                helperText: 'Used to estimate calories burned per run',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final name = nameCtrl.text.trim().isEmpty ? 'Athlete' : nameCtrl.text.trim();
      final parsedWeight = double.tryParse(weightCtrl.text.trim());
      final weight = (parsedWeight != null && parsedWeight >= 25 && parsedWeight <= 250)
          ? parsedWeight
          : currentWeight;

      HapticFeedback.selectionClick();
      await ref.read(profileProvider.notifier).updateProfile(
            name: name,
            weightKg: weight,
          );
    }
  }

  Future<void> _importGpx() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();

    try {
      final file = await FilePicker.pickFile(type: FileType.any);
      if (file == null) return;

      final path = file.path;
      if (path == null) {
        _showMessage('Selected file path could not be read.', isError: true);
        return;
      }

      if (!path.toLowerCase().endsWith('.gpx')) {
        _showMessage('Please choose a .gpx file.', isError: true);
        return;
      }

      final weightKg = ref.read(profileProvider).weightKg;
      final parsedRuns = await GpxBackupService.parseGpxFile(
        path,
        weightKg: weightKg,
      );
      final count = await ref.read(runsProvider.notifier).importRuns(parsedRuns);

      if (!mounted) return;
      _showMessage('Imported $count run${count == 1 ? '' : 's'} from GPX!');
      ref.read(navigationProvider.notifier).selectTab(EnmaTab.history);
    } catch (e) {
      if (!mounted) return;
      _showMessage('GPX import failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportBackup() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();

    try {
      final runs = ref.read(runsProvider).value ?? const [];
      if (runs.isEmpty) {
        _showMessage('No runs to export yet.');
        return;
      }

      final backupPath = await GpxBackupService.exportBackupJson(runs);
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(backupPath)],
          text: 'ENMA Run Backup (${runs.length} runs)',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('Backup export failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: isError ? EnmaColors.danger : EnmaColors.textPrimary,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final runs = ref.watch(runsProvider).value ?? const [];
    final hasPhoto =
        profile.photoPath != null && File(profile.photoPath!).existsSync();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Text('Profile', style: EnmaTypography.headingLarge()),
          const SizedBox(height: 14),

          // Athlete Identity Card
          EnmaCard(
            child: Row(
              children: [
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: EnmaColors.accentSoft,
                        backgroundImage: hasPhoto
                            ? FileImage(File(profile.photoPath!))
                            : null,
                        child: hasPhoto
                            ? null
                            : const Icon(
                                Icons.directions_run_rounded,
                                color: EnmaColors.accent,
                                size: 30,
                              ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: EnmaColors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.name, style: EnmaTypography.headingMedium()),
                      const SizedBox(height: 3),
                      Text(
                        '${profile.weightKg.toStringAsFixed(1)} kg • ${runs.length} run${runs.length == 1 ? '' : 's'} logged',
                        style: EnmaTypography.bodySecondary(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit profile',
                  onPressed: () =>
                      _editProfileDetails(profile.name, profile.weightKg),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: EnmaColors.accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Units preference
          EnmaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('UNITS', style: EnmaTypography.statLabel()),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Distance & Pace Units',
                            style: EnmaTypography.body(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            profile.useMiles
                                ? 'Miles (mi, min/mi, ft)'
                                : 'Kilometers (km, min/km, m)',
                            style: EnmaTypography.bodySecondary(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: WidgetStateProperty.resolveWith((s) {
                          if (s.contains(WidgetState.selected)) {
                            return EnmaColors.accent;
                          }
                          return EnmaColors.surfaceSubtle;
                        }),
                        foregroundColor: WidgetStateProperty.resolveWith((s) {
                          if (s.contains(WidgetState.selected)) {
                            return Colors.white;
                          }
                          return EnmaColors.textSecondary;
                        }),
                      ),
                      segments: const [
                        ButtonSegment(value: false, label: Text('km')),
                        ButtonSegment(value: true, label: Text('mi')),
                      ],
                      selected: {profile.useMiles},
                      onSelectionChanged: (sel) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(profileProvider.notifier)
                            .updateProfile(useMiles: sel.first);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // GPX Import & Backup Export
          EnmaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DATA & BACKUP', style: EnmaTypography.statLabel()),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: EnmaColors.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.file_upload_outlined,
                      color: EnmaColors.accent,
                    ),
                  ),
                  title: Text(
                    'Import GPX Run',
                    style: EnmaTypography.body(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Load .gpx tracks from watches or other apps',
                    style: EnmaTypography.bodySecondary(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _busy ? null : _importGpx,
                ),
                const Divider(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: EnmaColors.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.ios_share_rounded,
                      color: EnmaColors.accent,
                    ),
                  ),
                  title: Text(
                    'Export Backup File',
                    style: EnmaTypography.body(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Save all runs & GPS routes as JSON backup',
                    style: EnmaTypography.bodySecondary(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _busy ? null : _exportBackup,
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),
          Center(
            child: Column(
              children: [
                const EnmaLogo(fontSize: 20),
                const SizedBox(height: 6),
                Text(
                  'SINGLE-USER OFFLINE TRACKER',
                  style: EnmaTypography.statLabel(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
