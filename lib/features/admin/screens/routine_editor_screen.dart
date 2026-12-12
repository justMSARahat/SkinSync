
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RoutineEditorScreen extends StatefulWidget {
  const RoutineEditorScreen({
    super.key,
    this.template,
  });

  final Map<String, dynamic>? template;

  @override
  State<RoutineEditorScreen> createState() =>
      _RoutineEditorScreenState();
}

class _RoutineEditorScreenState extends State<RoutineEditorScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const muted = Color(0xFF886F6D);

  final db = Supabase.instance.client;
  final title = TextEditingController();
  final description = TextEditingController();

  final List<_StepData> steps = [];

  String period = 'Morning';
  String skinType = 'All';
  bool published = false;
  bool loading = true;
  bool saving = false;
  bool authorized = false;
  String? error;

  static const skinTypes = [
    'All',
    'Normal',
    'Dry',
    'Oily',
    'Combination',
    'Sensitive',
  ];

  bool get editing => widget.template != null;

  @override
  void initState() {
    super.initState();

    final record = widget.template;

    if (record != null) {
      title.text = (record['title'] ?? '').toString();
      description.text =
          (record['description'] ?? '').toString();
      period = record['period'] == 'Evening'
          ? 'Evening'
          : 'Morning';

      final savedType = record['skin_type']?.toString();
      skinType = skinTypes.contains(savedType)
          ? savedType!
          : 'All';

      published = record['is_published'] == true;
    }

    initialize();
  }

  Future<void> initialize() async {
    try {
      final admin = await db.rpc('skinsync_is_admin');

      if (admin != true) {
        if (!mounted) return;
        setState(() {
          authorized = false;
          loading = false;
        });
        return;
      }

      if (editing) {
        final rows = await db
            .from('routine_template_steps')
            .select('id,step_order,step_name,instructions')
            .eq('template_id', widget.template!['id'])
            .order('step_order');

        for (final row in rows) {
          steps.add(
            _StepData(
              id: row['id'].toString(),
              name: (row['step_name'] ?? '').toString(),
              instructions: (row['instructions'] ?? '').toString(),
            ),
          );
        }
      } else {
        steps.add(_StepData());
      }

      if (!mounted) return;
      setState(() {
        authorized = true;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();

    for (final step in steps) {
      step.dispose();
    }

    super.dispose();
  }

  void addStep() {
    setState(() {
      steps.add(_StepData());
    });
  }

  void removeStep(int index) {
    if (steps.length <= 1) return;

    setState(() {
      final removed = steps.removeAt(index);
      removed.dispose();
    });
  }

  void reorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex--;

      final step = steps.removeAt(oldIndex);
      steps.insert(newIndex, step);
    });
  }

  void notify(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> save() async {
    if (saving || !authorized) return;

    if (title.text.trim().isEmpty) {
      notify('Please enter a routine title.');
      return;
    }

    if (steps.isEmpty ||
        steps.any((step) => step.name.text.trim().isEmpty)) {
      notify('Every routine step needs a name.');
      return;
    }

    final normalizedNames = steps
        .map((step) => step.name.text.trim().toLowerCase())
        .toList();

    if (normalizedNames.toSet().length != steps.length) {
      notify('Routine steps must have different names.');
      return;
    }

    setState(() => saving = true);

    String? templateId;
    bool createdNewTemplate = false;

    try {
      final templateData = <String, dynamic>{
        'title': title.text.trim(),
        'description': description.text.trim().isEmpty
            ? null
            : description.text.trim(),
        'period': period,
        'skin_type': skinType == 'All' ? null : skinType,
        'is_published': published,
      };

      if (editing) {
        templateId = widget.template!['id'].toString();

        await db
            .from('routine_templates')
            .update(templateData)
            .eq('id', templateId);
      } else {
        // A new template is kept as a draft until all
        // steps have been saved successfully.
        final created = await db
            .from('routine_templates')
            .insert({
          ...templateData,
          'is_published': false,
        })
            .select('id')
            .single();

        templateId = created['id'].toString();
        createdNewTemplate = true;
      }

      // Replace the template's step list in the chosen order.
      // For a production admin panel, move this operation
      // into a PostgreSQL transaction through a secured RPC.
      await db
          .from('routine_template_steps')
          .delete()
          .eq('template_id', templateId);

      final stepRows = <Map<String, dynamic>>[];

      for (int index = 0; index < steps.length; index++) {
        final step = steps[index];

        stepRows.add({
          'template_id': templateId,
          'step_order': index + 1,
          'step_name': step.name.text.trim(),
          'instructions':
          step.instructions.text.trim().isEmpty
              ? null
              : step.instructions.text.trim(),
        });
      }

      await db.from('routine_template_steps').insert(stepRows);

      if (createdNewTemplate && published) {
        await db
            .from('routine_templates')
            .update({'is_published': true})
            .eq('id', templateId);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      notify(
        'Unable to save the routine completely: $e. '
            'Please review the template before publishing.',
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget input(
      String label,
      TextEditingController controller, {
        int lines = 1,
        String hint = '',
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: forest,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: controller,
          maxLines: lines,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: paper,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget stepCard(int index) {
    final step = steps[index];

    return Container(
      key: ObjectKey(step),
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFE4EBE2),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(color: forest),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Step ${index + 1}',
                  style: const TextStyle(
                    color: forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (steps.length > 1)
                IconButton(
                  onPressed: () => removeStep(index),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: muted,
                  ),
                ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.drag_handle,
                    color: forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: step.name,
            decoration: const InputDecoration(
              labelText: 'Step name',
              hintText: 'Example: Apply moisturizer',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: step.instructions,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Instructions',
              hintText: 'Describe how to perform this step...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: Text(
          editing ? 'Edit Routine' : 'New Routine',
        ),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: forest,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(child: Text(error!))
          : !authorized
          ? const Center(
        child: Text('Administrator access required.'),
      )
          : ListView(
        padding: const EdgeInsets.fromLTRB(
          22, 20, 22, 40,
        ),
        children: [
          const Text(
            'SKINSYNC / ROUTINE EDITOR',
            style: TextStyle(
              color: Color(0xFF78917C),
              letterSpacing: 1.2,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            editing
                ? 'Refine your\nritual.'
                : 'Create a\nnew ritual.',
            style: const TextStyle(
              fontSize: 39,
              color: forest,
              height: 1.14,
            ),
          ),
          const SizedBox(height: 24),
          input(
            'Routine title *',
            title,
            hint: 'Example: Gentle Morning Routine',
          ),
          const SizedBox(height: 18),
          input(
            'Description',
            description,
            lines: 3,
            hint: 'Describe the purpose of this routine',
          ),
          const SizedBox(height: 18),
          const Text(
            'Time of day',
            style: TextStyle(
              color: forest,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'Morning',
                label: Text('Morning'),
                icon: Icon(Icons.wb_sunny_outlined),
              ),
              ButtonSegment(
                value: 'Evening',
                label: Text('Evening'),
                icon: Icon(Icons.nightlight_outlined),
              ),
            ],
            selected: {period},
            onSelectionChanged: (value) =>
                setState(() => period = value.first),
          ),
          const SizedBox(height: 18),
          const Text(
            'Target skin type',
            style: TextStyle(
              color: forest,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: skinType,
            decoration: const InputDecoration(
              filled: true,
              fillColor: paper,
              border: OutlineInputBorder(),
            ),
            items: skinTypes
                .map(
                  (type) => DropdownMenuItem(
                value: type,
                child: Text(type),
              ),
            )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => skinType = value);
              }
            },
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Routine steps',
                  style: TextStyle(
                    color: forest,
                    fontSize: 23,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: addStep,
                icon: const Icon(Icons.add),
                label: const Text('Add Step'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics:
            const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: steps.length,
            onReorder: reorder,
            itemBuilder: (context, index) =>
                stepCard(index),
          ),
          const SizedBox(height: 15),
          Container(
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(18),
            ),
            child: SwitchListTile(
              value: published,
              activeColor: forest,
              title: const Text('Publish routine'),
              subtitle: const Text(
                'Make this routine template '
                    'available in SkinSync.',
              ),
              onChanged: (value) =>
                  setState(() => published = value),
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 58,
            child: ElevatedButton(
              onPressed: saving ? null : save,
              style: ElevatedButton.styleFrom(
                backgroundColor: forest,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(17),
                ),
              ),
              child: Text(
                saving ? 'Saving...' : 'Save Routine',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepData {
  _StepData({
    this.id,
    String name = '',
    String instructions = '',
  })  : name = TextEditingController(text: name),
        instructions =
        TextEditingController(text: instructions);

  final String? id;
  final TextEditingController name;
  final TextEditingController instructions;

  void dispose() {
    name.dispose();
    instructions.dispose();
  }
}
