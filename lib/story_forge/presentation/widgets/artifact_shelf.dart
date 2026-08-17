import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../domain/entities/visual_artifact.dart';

/// The row of pinned reference images sitting above the manuscript.
class ArtifactShelf extends StatelessWidget {
  const ArtifactShelf({
    super.key,
    required this.artifacts,
    required this.onAdd,
  });

  final List<VisualArtifact> artifacts;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: artifacts.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == artifacts.length) {
            return _AddTile(onTap: onAdd);
          }
          return _ArtifactTile(artifact: artifacts[index]);
        },
      ),
    );
  }
}

class _ArtifactTile extends StatelessWidget {
  const _ArtifactTile({required this.artifact});

  final VisualArtifact artifact;

  /// The tile shows a thumbnail only where the file is genuinely a local
  /// image. Everything else — a blob on the web, a document behind a content
  /// provider — gets its filename and extension, which is what the shelf is
  /// for anyway.
  File? get _localImage {
    if (kIsWeb || !artifact.isImage) return null;
    final uri = Uri.tryParse(artifact.path);
    if (uri == null || uri.scheme != 'file') return null;
    return File(uri.toFilePath());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final file = _localImage;

    return Container(
      width: 78,
      decoration: BoxDecoration(border: Border.all(color: scheme.rule)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: file == null
                ? Center(
                    child: Text(
                      artifact.kind,
                      style: GriotType.sectionLabel(context)
                          .copyWith(color: scheme.inkFaint),
                    ),
                  )
                : Image.file(
                    file,
                    fit: BoxFit.cover,
                    // A reference that has since been moved or deleted should
                    // not take the screen down with it.
                    errorBuilder: (context, _, _) => Center(
                      child: Text(
                        'MISSING',
                        style: GriotType.sectionLabel(context)
                            .copyWith(color: scheme.danger),
                      ),
                    ),
                  ),
          ),
          Container(height: 1, color: scheme.rule),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Text(
              artifact.filename.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GriotType.sectionLabel(context)
                  .copyWith(letterSpacing: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 78,
        decoration: BoxDecoration(border: Border.all(color: scheme.rule)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '+',
              style: GriotType.display(context)
                  .copyWith(fontSize: 22, color: scheme.inkDim),
            ),
            const SizedBox(height: 4),
            Text(
              'ADD PHOTO',
              style: GriotType.sectionLabel(context)
                  .copyWith(color: scheme.inkDim),
            ),
          ],
        ),
      ),
    );
  }
}
