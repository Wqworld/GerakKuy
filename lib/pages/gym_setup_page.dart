import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/models/templates.dart';
import 'package:gerakkuy/pages/active_tracking_page.dart';
import 'package:gerakkuy/services/template_storage.dart';
import 'package:gerakkuy/theme/app_colors.dart';

class GymSetupPage extends StatefulWidget {
  const GymSetupPage({super.key});

  @override
  State<GymSetupPage> createState() => _GymSetupPageState();
}

class _GymSetupPageState extends State<GymSetupPage> {
  final _storage = TemplateStorage();
  late TemplateBundle _bundle;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _bundle = TemplateBundle.defaults();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final loaded = await _storage.load();
    if (!mounted) return;
    setState(() {
      _bundle = loaded;
      if (_bundle.gymTemplates.isEmpty) {
        _selectedIndex = -1;
      } else if (_selectedIndex >= _bundle.gymTemplates.length) {
        _selectedIndex = 0;
      }
    });
  }

  List<GymTemplate> get _templates => _bundle.gymTemplates;

  Future<void> _deleteTemplate(int index) async {
    setState(() {
      _templates.removeAt(index);
      if (_templates.isEmpty) {
        _selectedIndex = -1;
      } else if (_selectedIndex >= _templates.length) {
        _selectedIndex = _templates.length - 1;
      }
    });
    await _storage.save(_bundle);
  }

  Future<void> _showTemplateEditor({GymTemplate? existing, int? index}) async {
    final saved = await showModalBottomSheet<GymTemplate>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgSheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _GymTemplateEditorSheet(existing: existing),
    );

    if (saved == null || !mounted) return;
    setState(() {
      if (index != null) {
        _templates[index] = saved;
        _selectedIndex = index;
      } else {
        _templates.insert(0, saved);
        _selectedIndex = 0;
      }
    });
    await _storage.save(_bundle);
  }

  Future<void> _startWorkout() async {
    if (_selectedIndex < 0 || _selectedIndex >= _templates.length) return;
    final selected = _templates[_selectedIndex];
    final saved = await Navigator.push<Activity>(
      context,
      MaterialPageRoute(
        builder: (_) => ActiveTrackingPage(
          category: 'Gym',
          routeName: selected.title,
          accentColor: AppColors.accentLime,
          isOutdoor: false,
          exercises: selected.exercises,
        ),
      ),
    );
    if (saved != null && mounted) {
      Navigator.pop(context, saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canStart =
        _selectedIndex >= 0 && _selectedIndex < _templates.length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: [
                  Material(
                    color: AppColors.bgIcon,
                    shape: const CircleBorder(
                      side: BorderSide(color: AppColors.borderCard),
                    ),
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.arrow_back_rounded, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gym Templates',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pick or create routines with sets & cues',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showTemplateEditor(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.runIconBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.accentLime.withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: AppColors.accentLime,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Baru',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accentLime,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _templates.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada template gym. Tekan + Baru untuk membuat.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      itemCount: _templates.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final template = _templates[index];
                        final isSelected = index == _selectedIndex;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedIndex = index),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.bgCard,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.accentLime
                                    : AppColors.borderCard,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        template.title,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.runIconBg
                                            : AppColors.bgIcon,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        template.durationLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? AppColors.accentLime
                                              : AppColors.muted,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _showTemplateEditor(
                                        existing: template,
                                        index: index,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.muted,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Edit template',
                                    ),
                                    IconButton(
                                      onPressed: () => _deleteTemplate(index),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: AppColors.muted,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Hapus template',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                for (var i = 0;
                                    i < template.exercises.length;
                                    i++) ...[
                                  Text(
                                    template.exercises[i].displayHeader,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (template.exercises[i].cue.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      template.exercises[i].cue,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                  if (i < template.exercises.length - 1)
                                    const SizedBox(height: 10),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: canStart ? _startWorkout : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentLime,
                    foregroundColor: AppColors.bgDark,
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: const Text('Start Gym Workout'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GymTemplateEditorSheet extends StatefulWidget {
  const _GymTemplateEditorSheet({this.existing});

  final GymTemplate? existing;

  @override
  State<_GymTemplateEditorSheet> createState() =>
      _GymTemplateEditorSheetState();
}

class _GymTemplateEditorSheetState extends State<_GymTemplateEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _durationCtrl;
  late final List<_ExerciseDraft> _rows;
  final List<_ExerciseDraft> _disposedRows = [];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _durationCtrl = TextEditingController(
      text: (existing?.durationMinutes ?? 40).toString(),
    );
    _rows = [
      if (existing != null && existing.exercises.isNotEmpty)
        for (final e in existing.exercises)
          _ExerciseDraft(
            name: e.name,
            sets: e.sets.toString(),
            reps: e.reps.toString(),
            cue: e.cue,
          )
      else
        _ExerciseDraft(name: '', sets: '3', reps: '12', cue: ''),
    ];
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _durationCtrl.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    for (final r in _disposedRows) {
      r.dispose();
    }
    super.dispose();
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12, color: AppColors.muted),
      isDense: true,
      filled: true,
      fillColor: AppColors.bgIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.borderCard),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.borderCard),
      ),
    );
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final exercises = _rows
        .map((r) {
          final name = r.nameCtrl.text.trim();
          if (name.isEmpty) return null;
          return ExerciseCue(
            name: name,
            sets: int.tryParse(r.setsCtrl.text) ?? 3,
            reps: int.tryParse(r.repsCtrl.text) ?? 10,
            cue: r.cueCtrl.text.trim(),
          );
        })
        .whereType<ExerciseCue>()
        .toList();

    if (title.isEmpty || exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nama rutinitas dan minimal 1 gerakan.'),
          backgroundColor: AppColors.bgCard,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      GymTemplate(
        id: widget.existing?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        durationMinutes: (int.tryParse(_durationCtrl.text) ?? 40).clamp(5, 240),
        exercises: exercises,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3A403D),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.existing == null
                    ? 'Template Gym Baru'
                    : 'Edit Template Gym',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _titleCtrl,
                      decoration: _inputDecoration(
                        'Nama rutinitas (mis. Push Day)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: _durationCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('Menit'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Daftar Gerakan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _rows.add(
                          _ExerciseDraft(name: '', sets: '3', reps: '12', cue: ''),
                        );
                      });
                    },
                    icon: const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: AppColors.accentLime,
                    ),
                    label: const Text(
                      'Tambah Gerakan',
                      style: TextStyle(
                        color: AppColors.accentLime,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              for (var i = 0; i < _rows.length; i++) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderCard),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _rows[i].nameCtrl,
                              decoration: _inputDecoration(
                                'Nama gerakan (mis. Squat)',
                              ),
                            ),
                          ),
                          if (_rows.length > 1)
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  _disposedRows.add(_rows.removeAt(i));
                                });
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.muted,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _rows[i].setsCtrl,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration('Set'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _rows[i].repsCtrl,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration('Reps'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _rows[i].cueCtrl,
                        decoration: _inputDecoration('Form cue (opsional)'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentLime,
                    foregroundColor: AppColors.bgDark,
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: const Text('Simpan Template'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseDraft {
  _ExerciseDraft({
    required String name,
    required String sets,
    required String reps,
    required String cue,
  }) : nameCtrl = TextEditingController(text: name),
       setsCtrl = TextEditingController(text: sets),
       repsCtrl = TextEditingController(text: reps),
       cueCtrl = TextEditingController(text: cue);

  final TextEditingController nameCtrl;
  final TextEditingController setsCtrl;
  final TextEditingController repsCtrl;
  final TextEditingController cueCtrl;

  void dispose() {
    nameCtrl.dispose();
    setsCtrl.dispose();
    repsCtrl.dispose();
    cueCtrl.dispose();
  }
}
