
import 'package:flutter/material.dart';

class DeleteConfirmationScreen extends StatefulWidget {
  const DeleteConfirmationScreen({
    super.key,
    this.title = 'Delete this item?',
    this.description =
    'This action cannot be undone. '
        'Please make sure you want to permanently '
        'remove this item.',
    this.itemName,
    this.onConfirm,
    this.confirmText = 'Delete Permanently',
  });

  final String title;
  final String description;
  final String? itemName;
  final Future<void> Function()? onConfirm;
  final String confirmText;

  @override
  State<DeleteConfirmationScreen> createState() =>
      _DeleteConfirmationScreenState();
}

class _DeleteConfirmationScreenState
    extends State<DeleteConfirmationScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);
  static const danger = Color(0xFFA95353);

  bool deleting = false;
  bool confirmed = false;
  String? error;

  Future<void> confirmDelete() async {
    if (deleting || !confirmed) return;

    setState(() {
      deleting = true;
      error = null;
    });

    try {
      // If a deletion callback exists, wait for it
      // to complete before reporting success.
      //
      // Otherwise return true so the caller can
      // perform its own deletion.
      if (widget.onConfirm != null) {
        await widget.onConfirm!();
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        error =
        'Could not delete the item. '
            'Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => deleting = false);
      }
    }
  }

  void cancel() {
    if (deleting) return;
    Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !deleting,
      child: Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          title: const Text('Delete Confirmation'),
          backgroundColor: cream,
          foregroundColor: forest,
          centerTitle: true,
          automaticallyImplyLeading: !deleting,
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                25, 25, 25, 38,
              ),
              child: Column(
                children: [
                  const Text(
                    'SKINSYNC / ACCOUNT SAFETY',
                    style: TextStyle(
                      color: sage,
                      letterSpacing: 1.2,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 37),

                  Container(
                    width: 158,
                    height: 158,
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius:
                      BorderRadius.circular(46),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 75,
                      color: danger,
                    ),
                  ),

                  const SizedBox(height: 34),

                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: forest,
                      fontSize: 37,
                      height: 1.14,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    widget.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 15,
                      height: 1.65,
                    ),
                  ),

                  if (widget.itemName != null &&
                      widget.itemName!.trim().isNotEmpty) ...[
                    const SizedBox(height: 21),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: paper,
                        borderRadius:
                        BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'SELECTED ITEM',
                            style: TextStyle(
                              color: sage,
                              fontSize: 11,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            widget.itemName!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: forest,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  Container(
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius:
                      BorderRadius.circular(19),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: danger,
                          size: 30,
                        ),
                        SizedBox(width: 13),
                        Expanded(
                          child: Text(
                            'Deleted records may not be '
                                'recoverable. Review your '
                                'choice before continuing.',
                            style: TextStyle(
                              color: muted,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius:
                      BorderRadius.circular(16),
                    ),
                    child: CheckboxListTile(
                      value: confirmed,
                      activeColor: forest,
                      controlAffinity:
                      ListTileControlAffinity.leading,
                      title: const Text(
                        'I understand that this '
                            'action cannot be undone.',
                        style: TextStyle(
                          color: forest,
                          fontSize: 13,
                        ),
                      ),
                      onChanged: deleting
                          ? null
                          : (value) {
                        setState(() {
                          confirmed = value ?? false;
                        });
                      },
                    ),
                  ),

                  if (error != null) ...[
                    const SizedBox(height: 15),
                    Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: danger),
                    ),
                  ],

                  const SizedBox(height: 27),

                  SizedBox(
                    width: double.infinity,
                    height: 57,
                    child: ElevatedButton.icon(
                      onPressed: confirmed && !deleting
                          ? confirmDelete
                          : null,
                      icon: deleting
                          ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Icon(
                        Icons.delete_forever_outlined,
                      ),
                      label: Text(
                        deleting
                            ? 'Deleting...'
                            : widget.confirmText,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: danger,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                        danger.withOpacity(0.35),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(17),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: deleting ? null : cancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: forest,
                        side: const BorderSide(
                          color: forest,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(17),
                        ),
                      ),
                      child: const Text('Keep This Item'),
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Your information. Your decision.',
                    style: TextStyle(
                      color: sage,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
