import 'package:flutter/material.dart';
import '../../core/models/acoustic_template_model.dart';
import '../../theme/hbkg_style.dart';

/// Modal dialog for managing, editing, adding, and saving acoustic metadata templates
Future<void> showTemplateManagerDialog(
  BuildContext context, {
  Function(AcousticTemplate)? onApplyTemplate,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _TemplateManagerModal(onApplyTemplate: onApplyTemplate),
  );
}

class _TemplateManagerModal extends StatefulWidget {
  final Function(AcousticTemplate)? onApplyTemplate;

  const _TemplateManagerModal({this.onApplyTemplate});

  @override
  State<_TemplateManagerModal> createState() => _TemplateManagerModalState();
}

class _TemplateManagerModalState extends State<_TemplateManagerModal> {
  List<AcousticTemplate> _templates = [];
  int _selectedIndex = 0;
  bool _isLoading = true;
  bool _isModified = false;

  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _iconCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController();
    _descCtrl = TextEditingController();
    _iconCtrl = TextEditingController();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final list = await AcousticTemplateService.loadTemplates();
    if (!mounted) return;
    setState(() {
      _templates = list;
      _selectedIndex = 0;
      _isLoading = false;
      _updateCurrentControllers();
    });
  }

  void _updateCurrentControllers() {
    if (_templates.isEmpty || _selectedIndex >= _templates.length) return;
    final cur = _templates[_selectedIndex];
    _titleCtrl.text = cur.title;
    _descCtrl.text = cur.description;
    _iconCtrl.text = cur.icon;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _iconCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    await AcousticTemplateService.saveTemplates(_templates);
    setState(() => _isModified = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Acoustic templates saved successfully!'),
        backgroundColor: HbkgColors.greenDark,
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _addNewTemplate() {
    final newTmpl = AcousticTemplate(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: 'New Custom Template',
      description: 'User-configured acoustic measurement metadata template',
      icon: '📝',
      isCustom: true,
      slots: List.generate(
        9,
        (i) => SlotConfig(
          slot: i + 1,
          enabled: i < 4,
          name: i == 0
              ? 'Project'
              : i == 1
                  ? 'Operator'
                  : i == 2
                      ? 'Location'
                      : i == 3
                          ? 'Client'
                          : i == 8
                              ? 'GPS Location'
                              : 'Field ${i + 1}',
          type: 0,
          text: i == 8 ? '6.900295, 79.926210' : '',
        ),
      ),
    );

    setState(() {
      _templates.add(newTmpl);
      _selectedIndex = _templates.length - 1;
      _isModified = true;
      _updateCurrentControllers();
    });
  }

  void _deleteCurrentTemplate() {
    if (_templates.length <= 1) return;
    setState(() {
      _templates.removeAt(_selectedIndex);
      _selectedIndex = _selectedIndex.clamp(0, _templates.length - 1);
      _isModified = true;
      _updateCurrentControllers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      children: [
                        const Icon(Icons.library_books_outlined, color: HbkgColors.greenLive, size: 24),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Acoustic Metadata Template Library',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Manage, customize, and save multi-slot metadata templates for SLM Web-XI setup',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        if (_isModified)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.amber),
                            ),
                            child: const Text('Unsaved Changes', style: TextStyle(fontSize: 10, color: Colors.amber, fontWeight: FontWeight.bold)),
                          ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const Divider(height: 20),

                    // Main Content: Left side templates list, Right side editor
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left column: Template selection list
                          SizedBox(
                            width: 280,
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Templates', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline, color: HbkgColors.greenLive, size: 20),
                                      tooltip: 'Create New Template',
                                      onPressed: _addNewTemplate,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Expanded(
                                  child: ListView.separated(
                                    itemCount: _templates.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                                    itemBuilder: (ctx, idx) {
                                      final tmpl = _templates[idx];
                                      final isSelected = idx == _selectedIndex;
                                      return ListTile(
                                        dense: true,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          side: BorderSide(
                                            color: isSelected ? HbkgColors.greenLive : Colors.transparent,
                                            width: 1.2,
                                          ),
                                        ),
                                        tileColor: isSelected
                                            ? HbkgColors.greenLive.withValues(alpha: 0.12)
                                            : (isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF8FAFC)),
                                        leading: Text(tmpl.icon, style: const TextStyle(fontSize: 18)),
                                        title: Text(
                                          tmpl.title,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                            color: isSelected ? HbkgColors.greenLive : null,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        subtitle: Text(
                                          tmpl.description,
                                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        onTap: () {
                                          setState(() {
                                            _selectedIndex = idx;
                                            _updateCurrentControllers();
                                          });
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const VerticalDivider(width: 24),

                          // Right column: Template properties & slot configurations
                          Expanded(
                            child: _templates.isEmpty
                                ? const Center(child: Text('No templates available'))
                                : _buildTemplateEditor(context, _templates[_selectedIndex]),
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 20),

                    // Bottom action row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.restore, size: 16),
                          label: const Text('Reset to Factory Presets', style: TextStyle(fontSize: 11)),
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('Reset Templates?'),
                                content: const Text('This will restore the 4 built-in acoustic templates and delete any custom templates.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                                  FilledButton(
                                    style: FilledButton.styleFrom(backgroundColor: HbkgColors.redOverload),
                                    onPressed: () => Navigator.pop(c, true),
                                    child: const Text('Reset'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true) {
                              final resetList = await AcousticTemplateService.resetToDefaults();
                              setState(() {
                                _templates = resetList;
                                _selectedIndex = 0;
                                _isModified = false;
                                _updateCurrentControllers();
                              });
                            }
                          },
                        ),
                        Wrap(
                          spacing: 10,
                          children: [
                            if (widget.onApplyTemplate != null)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: HbkgColors.blueSecondary,
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(Icons.check, size: 16),
                                label: const Text('Apply To Active Editor'),
                                onPressed: () {
                                  widget.onApplyTemplate!(_templates[_selectedIndex]);
                                  Navigator.of(context).pop();
                                },
                              ),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: HbkgColors.greenDark,
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.save_outlined, size: 16),
                              label: const Text('Save Templates'),
                              onPressed: _saveChanges,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildTemplateEditor(BuildContext context, AcousticTemplate current) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 60,
                child: TextField(
                  controller: _iconCtrl,
                  decoration: const InputDecoration(labelText: 'Icon', isDense: true),
                  textAlign: TextAlign.center,
                  onChanged: (val) {
                    setState(() {
                      _templates[_selectedIndex] = current.copyWith(icon: val.trim().isNotEmpty ? val.trim() : '📋');
                      _isModified = true;
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'Template Title', isDense: true),
                  onChanged: (val) {
                    setState(() {
                      _templates[_selectedIndex] = current.copyWith(title: val);
                      _isModified = true;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              if (current.isCustom)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: HbkgColors.redOverload, size: 20),
                  tooltip: 'Delete Template',
                  onPressed: _deleteCurrentTemplate,
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _descCtrl,
            decoration: const InputDecoration(labelText: 'Description', isDense: true),
            onChanged: (val) {
              setState(() {
                _templates[_selectedIndex] = current.copyWith(description: val);
                _isModified = true;
              });
            },
          ),
          const SizedBox(height: 14),
          const Text('9 Metadata Slot Definitions:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(height: 6),

          // List of 9 slots in this template
          ...List.generate(9, (slotIdx) {
            final slotNum = slotIdx + 1;
            final slotConfig = slotIdx < current.slots.length
                ? current.slots[slotIdx]
                : SlotConfig(slot: slotNum, enabled: slotNum <= 4, name: 'Field $slotNum', type: 0);

            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: slotConfig.enabled
                    ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05)
                    : Colors.white.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: slotConfig.enabled ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3) : Colors.white12,
                ),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: slotConfig.enabled,
                    visualDensity: VisualDensity.compact,
                    onChanged: (val) {
                      _updateSlot(slotIdx, slotConfig.copyWith(enabled: val ?? false));
                    },
                  ),
                  Text('$slotNum.', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      initialValue: slotConfig.name,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        border: OutlineInputBorder(),
                        labelText: 'Label',
                      ),
                      onChanged: (val) {
                        _updateSlot(slotIdx, slotConfig.copyWith(name: val));
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: TextFormField(
                      initialValue: slotConfig.type == 1
                          ? slotConfig.picklist.join(', ')
                          : slotConfig.text,
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        border: const OutlineInputBorder(),
                        labelText: slotConfig.type == 1 ? 'Options (comma sep)' : 'Default Value',
                      ),
                      onChanged: (val) {
                        if (slotConfig.type == 1) {
                          final items = val.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                          _updateSlot(slotIdx, slotConfig.copyWith(picklist: items));
                        } else {
                          _updateSlot(slotIdx, slotConfig.copyWith(text: val));
                        }
                      },
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  void _updateSlot(int slotIdx, SlotConfig updated) {
    final curSlots = List<SlotConfig>.from(_templates[_selectedIndex].slots);
    while (curSlots.length <= slotIdx) {
      curSlots.add(SlotConfig(slot: curSlots.length + 1, name: 'Field ${curSlots.length + 1}'));
    }
    curSlots[slotIdx] = updated;
    setState(() {
      _templates[_selectedIndex] = _templates[_selectedIndex].copyWith(slots: curSlots);
      _isModified = true;
    });
  }
}
