
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class IngredientEditorScreen extends StatefulWidget {
  const IngredientEditorScreen({
    super.key,
    this.ingredient,
  });

  final Map<String, dynamic>? ingredient;

  @override
  State<IngredientEditorScreen> createState() =>
      _IngredientEditorScreenState();
}

class _IngredientEditorScreenState
    extends State<IngredientEditorScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const muted = Color(0xFF886F6D);

  final name = TextEditingController();
  final description = TextEditingController();
  final benefits = TextEditingController();
  final cautions = TextEditingController();

  bool published = false;
  bool saving = false;
  bool loading = true;
  bool authorized = false;
  String? error;

  bool get editing => widget.ingredient != null;

  @override
  void initState() {
    super.initState();

    final item = widget.ingredient;
    if (item != null) {
      name.text = (item['name'] ?? '').toString();
      description.text = (item['description'] ?? '').toString();
      benefits.text = (item['benefits'] ?? '').toString();
      cautions.text = (item['cautions'] ?? '').toString();
      published = item['is_published'] == true;
    }

    verifyAdmin();
  }

  Future<void> verifyAdmin() async {
    try {
      final result =
      await Supabase.instance.client.rpc('skinsync_is_admin');

      if (!mounted) return;
      setState(() {
        authorized = result == true;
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
    name.dispose();
    description.dispose();
    benefits.dispose();
    cautions.dispose();
    super.dispose();
  }

  void notify(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> save() async {
    if (saving || !authorized) return;

    if (name.text.trim().isEmpty) {
      notify('Ingredient name is required.');
      return;
    }

    setState(() => saving = true);

    final data = <String, dynamic>{
      'name': name.text.trim(),
      'description': description.text.trim().isEmpty
          ? null
          : description.text.trim(),
      'benefits': benefits.text.trim().isEmpty
          ? null
          : benefits.text.trim(),
      'cautions': cautions.text.trim().isEmpty
          ? null
          : cautions.text.trim(),
      'is_published': published,
    };

    try {
      final db = Supabase.instance.client;

      if (editing) {
        await db
            .from('ingredients')
            .update(data)
            .eq('id', widget.ingredient!['id']);
      } else {
        await db.from('ingredients').insert(data);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      notify('Could not save ingredient: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget field(
      String label,
      TextEditingController controller, {
        int lines = 1,
        String hint = '',
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 19),
      child: Column(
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: Text(editing ? 'Edit Ingredient' : 'New Ingredient'),
        backgroundColor: cream,
        foregroundColor: forest,
        centerTitle: true,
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
        padding: const EdgeInsets.all(23),
        children: [
          const Text(
            'SKINSYNC / INGREDIENT EDITOR',
            style: TextStyle(
              color: Color(0xFF78917C),
              letterSpacing: 1.2,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            editing
                ? 'Refine the\ndetails.'
                : 'Add an\ningredient.',
            style: const TextStyle(
              fontSize: 39,
              height: 1.15,
              color: forest,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Write balanced educational information '
                'without unsupported medical claims.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 26),
          field(
            'Ingredient name *',
            name,
            hint: 'Example: Niacinamide',
          ),
          field(
            'Description',
            description,
            lines: 4,
            hint: 'What is this ingredient?',
          ),
          field(
            'Potential benefits',
            benefits,
            lines: 5,
            hint: 'Describe possible skincare uses...',
          ),
          field(
            'Cautions and limitations',
            cautions,
            lines: 5,
            hint:
            'Irritation, sensitivity, compatibility...',
          ),
          Container(
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(18),
            ),
            child: SwitchListTile(
              activeColor: forest,
              value: published,
              title: const Text('Publish ingredient'),
              subtitle: const Text(
                'Published ingredients can appear '
                    'in the skincare library.',
              ),
              onChanged: (value) =>
                  setState(() => published = value),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 57,
            child: ElevatedButton(
              onPressed: saving ? null : save,
              style: ElevatedButton.styleFrom(
                backgroundColor: forest,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                saving
                    ? 'Saving...'
                    : editing
                    ? 'Save Changes'
                    : 'Create Ingredient',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
