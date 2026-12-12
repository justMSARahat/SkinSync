
import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../widgets/progress_ui.dart';
import '../../../../core/theme/app_colors.dart';

class BeforeAfterScreen extends StatefulWidget {
  const BeforeAfterScreen({super.key});

  @override
  State<BeforeAfterScreen> createState() =>
      _BeforeAfterScreenState();
}

class _BeforeAfterScreenState extends State<BeforeAfterScreen> {
  late Future<List<Map<String, dynamic>>> photos;

  int before = 0;
  int after = 1;
  double split = .5;

  @override
  void initState() {
    super.initState();
    photos = ProgressService.instance.photos();
  }

  @override
  Widget build(BuildContext context) {
    return ProgressUi.page(
      context,
      'Before & After',
      'Before & after',
      'Two moments, one personal journey.',
      [
        FutureBuilder<List<Map<String, dynamic>>>(
          future: photos,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProgressUi.message(
                'Could not load photos: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final all = snapshot.data!;

            if (all.length < 2) {
              return Column(
                children: [
                  ProgressUi.empty(
                    'Two photos needed',
                    'Upload at least two dated progress photos before comparing.',
                    Icons.compare_outlined,
                  ),
                  ProgressUi.gap(),
                  ProgressUi.action(
                    'Upload progress photo',
                        () => ProgressUi.go(context, 49),
                  ),
                ],
              );
            }

            final a =
            all[before.clamp(0, all.length - 1)];
            final b =
            all[after.clamp(0, all.length - 1)];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Before photo',
                  style: TextStyle(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                DropdownButton<int>(
                  isExpanded: true,
                  value: before,
                  items: List.generate(
                    all.length,
                        (index) => DropdownMenuItem(
                      value: index,
                      child: Text(
                        ProgressUi.displayDate(
                          all[index]['photo_taken_at'] ??
                              all[index]['created_at'],
                        ),
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => before = value);
                    }
                  },
                ),
                const Text(
                  'After photo',
                  style: TextStyle(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                DropdownButton<int>(
                  isExpanded: true,
                  value: after,
                  items: List.generate(
                    all.length,
                        (index) => DropdownMenuItem(
                      value: index,
                      child: Text(
                        ProgressUi.displayDate(
                          all[index]['photo_taken_at'] ??
                              all[index]['created_at'],
                        ),
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => after = value);
                    }
                  },
                ),
                if (before == after)
                  ProgressUi.message(
                    'Choose two different photos for comparison.',
                  ),
                if (before != after)
                  FutureBuilder<List<String>>(
                    future: Future.wait([
                      ProgressService.instance.signedPhotoUrl(
                        a['storage_path'] as String,
                      ),
                      ProgressService.instance.signedPhotoUrl(
                        b['storage_path'] as String,
                      ),
                    ]),
                    builder: (context, urls) {
                      if (urls.hasError) {
                        return ProgressUi.message(
                          'Could not load comparison photos.',
                        );
                      }

                      if (!urls.hasData) {
                        return const SizedBox(
                          height: 280,
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          return ClipRRect(
                            borderRadius:
                            BorderRadius.circular(20),
                            child: SizedBox(
                              height: 320,
                              width: double.infinity,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(
                                    urls.data![1],
                                    fit: BoxFit.cover,
                                  ),
                                  ClipRect(
                                    clipper: _SplitClip(split),
                                    child: Image.network(
                                      urls.data![0],
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    left:
                                    constraints.maxWidth *
                                        split -
                                        1,
                                    top: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Positioned(
                                    top: 12,
                                    left: 12,
                                    child: _Mark('BEFORE'),
                                  ),
                                  const Positioned(
                                    top: 12,
                                    right: 12,
                                    child: _Mark('AFTER'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ProgressUi.gap(16),
                const Text(
                  'Drag to compare',
                  style: TextStyle(
                    color: AppColors.forest,
                  ),
                ),
                Slider(
                  value: split,
                  min: 0,
                  max: 1,
                  onChanged: (value) {
                    setState(() => split = value);
                  },
                ),
                ProgressUi.message(
                  'Photos may differ because of lighting, '
                      'angles and camera settings. '
                      'This comparison is not a medical assessment.',
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      color: Colors.black54,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _SplitClip extends CustomClipper<Rect> {
  const _SplitClip(this.value);

  final double value;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(
      0,
      0,
      size.width * value,
      size.height,
    );
  }

  @override
  bool shouldReclip(_SplitClip oldClipper) {
    return oldClipper.value != value;
  }
}
