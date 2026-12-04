import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/consistency/providers/consistency_provider.dart';
import 'package:fitme/features/consistency/models/consistency_models.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

const _tabular = [FontFeature.tabularFigures()];

// ── GLOBAL DEBUG PROVIDER (Riverpod 3.0 Safe) ────────────────────────
class DebugStreakLevelNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void cycle() {
    if (state == null) {
      state = 0;
    } else if (state! >= 5) {
      state = null;
    } else {
      state = state! + 1;
    }
  }
}

final debugStreakLevelProvider =
    NotifierProvider<DebugStreakLevelNotifier, int?>(
      DebugStreakLevelNotifier.new,
    );

class StreakScreen extends ConsumerWidget {
  const StreakScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotAsync = ref.watch(consistencySnapshotProvider);
    final debugLevel = ref.watch(debugStreakLevelProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Streak'),
        actions: [
          // ── DEBUG BUTTON (debug builds only) ────────────────────────
          if (kDebugMode)
            IconButton(
              tooltip: 'Debug 3D Models',
              icon: Icon(
                debugLevel == null
                    ? Icons.bug_report_outlined
                    : Icons.bug_report,
                color: AppTheme.textSecondary,
              ),
              onPressed: () =>
                  ref.read(debugStreakLevelProvider.notifier).cycle(),
            ),
        ],
      ),
      body: Column(
        children: [
          if (debugLevel != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: Space.s4),
              color: AppTheme.surfaceSecondary,
              child: Text(
                'DEBUG MODE: Forcing Level $debugLevel',
                textAlign: TextAlign.center,
                style: AppTheme.text.overline,
              ),
            ),
          Expanded(
            child: snapshotAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: AppTheme.accent),
              ),
              error: (e, _) => Center(
                child: Text(
                  '$e',
                  style: AppTheme.text.body.copyWith(color: AppTheme.error),
                ),
              ),
              data: (snap) {
                final displayLevel =
                    debugLevel ?? _levelFor(snap.currentStreak);

                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.only(
                    top: Space.s16,
                    bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
                  ),
                  children: [
                    // ── Reusable 3D Widget, large and centred ──
                    Center(
                      child: SizedBox(
                        width: 340,
                        height: 170,
                        child: FitMe3DModel(level: displayLevel),
                      ),
                    ),
                    const SizedBox(height: Space.s4),
                    Text(
                      'Drag to view from any angle',
                      textAlign: TextAlign.center,
                      style: AppTheme.text.caption,
                    ),
                    const SizedBox(height: Space.s24),
                    Text(
                      (debugLevel != null ? StreakLevel.values[debugLevel] : snap.streakLevel).efficiencyLabel.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: AppTheme.text.overline,
                    ),
                    const SizedBox(height: Space.s8),
                    Text(
                      '${snap.currentStreak}',
                      textAlign: TextAlign.center,
                      style: AppTheme.text.stat.copyWith(
                        fontSize: TypeScale.giant,
                        fontWeight: FontWeights.bold,
                        letterSpacing: -2,
                        height: 1,
                        fontFeatures: _tabular,
                      ),
                    ),
                    const SizedBox(height: Space.s4),
                    Text(
                      'day streak',
                      textAlign: TextAlign.center,
                      style: AppTheme.text.body.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: Space.s4),

                    // Days to next level
                    _buildNextLevelInfo(snap),

                    // ── Stats ──
                    const GroupHeader('Stats'),
                    InsetGroup(
                      separatorIndent: Space.s48,
                      children: [
                        _StatRow(
                          icon: Icons.emoji_events_outlined,
                          label: 'Longest',
                          value: '${snap.longestStreak}d',
                        ),
                        _StatRow(
                          icon: Icons.view_week_outlined,
                          label: 'This Week',
                          value: '${snap.weeklyActiveDays}/7',
                        ),
                        _StatRow(
                          icon: Icons.calendar_month_outlined,
                          label: 'This Month',
                          value: '${snap.monthlyActiveDays}d',
                        ),
                      ],
                    ),

                    // ── Progress ──
                    const GroupHeader('Next Efficiency Level'),
                    InsetGroup(
                      padding: const EdgeInsets.all(Space.s16),
                      children: [_LevelProgressBar(snap: snap)],
                    ),

                    // ── Last 4 weeks ──
                    const GroupHeader('Last 4 Weeks'),
                    InsetGroup(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.s8,
                        vertical: Space.s12,
                      ),
                      children: [_WeeklyGrid(hitDays: snap.hitDays)],
                    ),

                    // ── Levels ──
                    const GroupHeader('Efficiency Levels'),
                    _ProgressionLevels(currentLevel: displayLevel),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextLevelInfo(ConsistencySnapshot snap) {
    if (snap.streakLevel == StreakLevel.maxLevel) {
      return const SizedBox();
    }

    return Text(
      '${snap.daysToNextLevel} more days to ${snap.nextLevelLabel}',
      textAlign: TextAlign.center,
      style: AppTheme.text.bodySecondary,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TRUE 3D RENDER ENGINE
// ═══════════════════════════════════════════════════════════════════════════

class V3 {
  double x, y, z;
  V3(this.x, this.y, this.z);
}

class Face {
  final List<V3> vertices;
  final Color baseColor;
  final String? label;
  final double? radius;

  List<V3> projected = [];
  double centerZ = 0;
  bool visible = true;
  Color renderColor = Colors.black;

  Face(this.vertices, this.baseColor, {this.label, this.radius}) {
    projected = List.generate(vertices.length, (_) => V3(0, 0, 0));
  }
}

class True3DGeometry {
  static const Color silverSleeve = FixedColors.steelLight;
  static const Color collar = FixedColors.collar;
  static const Color bronze = FixedColors.bronze;
  static const Color silver = FixedColors.silver;
  static const Color gold = FixedColors.gold;

  /// Plate colors per barbell level, inside → out, in that level's material.
  static List<Color> platesFor(int level) => switch (level) {
    3 => const [FixedColors.platinum],
    4 => const [FixedColors.diamond, FixedColors.diamondDeep],
    _ => const [
      FixedColors.obsidian,
      FixedColors.obsidianSheen,
      FixedColors.obsidian,
      FixedColors.obsidianSheen,
    ],
  };

  static void _addCylinder(
    List<Face> faces,
    double xCenter,
    double length,
    double radius,
    Color color, {
    int segments = 24,
    String? labelLeft,
    String? labelRight,
  }) {
    double half = length / 2;
    List<V3> leftCircle = [];
    List<V3> rightCircle = [];

    for (int i = 0; i < segments; i++) {
      double a = i * 2 * math.pi / segments;
      double y = radius * math.cos(a);
      double z = radius * math.sin(a);
      leftCircle.add(V3(xCenter - half, y, z));
      rightCircle.add(V3(xCenter + half, y, z));
    }

    faces.add(
      Face(
        leftCircle.reversed.toList(),
        color,
        label: labelLeft,
        radius: radius,
      ),
    );
    faces.add(
      Face(rightCircle.toList(), color, label: labelRight, radius: radius),
    );

    for (int i = 0; i < segments; i++) {
      int next = (i + 1) % segments;
      faces.add(
        Face([
          leftCircle[i],
          rightCircle[i],
          rightCircle[next],
          leftCircle[next],
        ], color),
      );
    }
  }

  static List<Face> build(int level) {
    List<Face> faces = [];
    if (level == 0) {
      // Bronze: a light dumbbell, cast in bronze.
      _addCylinder(faces, 0.0, 0.28, 0.05, bronze);
      _addCylinder(faces, -0.18, 0.08, 0.16, bronze, labelLeft: "FITME");
      _addCylinder(faces, 0.18, 0.08, 0.16, bronze, labelRight: "FITME");
    } else if (level == 1) {
      // Silver: a heavier dumbbell with silver heads on a chrome handle.
      _addCylinder(faces, 0.0, 0.26, 0.04, silverSleeve);
      _addCylinder(faces, -0.15, 0.04, 0.22, silver);
      _addCylinder(faces, -0.19, 0.04, 0.22, silver, labelLeft: "FITME");
      _addCylinder(faces, -0.22, 0.02, 0.10, silverSleeve);
      _addCylinder(faces, 0.15, 0.04, 0.22, silver);
      _addCylinder(faces, 0.19, 0.04, 0.22, silver, labelRight: "FITME");
      _addCylinder(faces, 0.22, 0.02, 0.10, silverSleeve);
    } else {
      // Gold: the bare bar is gold. From Platinum up the bar is chrome and
      // the plates carry the level's material.
      final bar = level == 2 ? gold : silverSleeve;
      final plates = level >= 3 ? platesFor(level) : const <Color>[];
      _addCylinder(faces, 0.0, 1.0, 0.035, bar);
      _addCylinder(faces, -0.52, 0.04, 0.07, collar);
      _addCylinder(faces, 0.52, 0.04, 0.07, collar);

      if (level == 2) {
        // Gold: one small gold plate on each side.
        _addCylinder(faces, -0.565, 0.05, 0.20, gold, labelLeft: "FITME");
        _addCylinder(faces, 0.565, 0.05, 0.20, gold, labelRight: "FITME");
      }

      if (level >= 3) {
        _addCylinder(
          faces,
          -0.57,
          0.06,
          0.40,
          plates[0],
          labelLeft: level == 3 ? "FITME" : null,
        );
        _addCylinder(
          faces,
          0.57,
          0.06,
          0.40,
          plates[0],
          labelRight: level == 3 ? "FITME" : null,
        );
      }
      if (level >= 4) {
        _addCylinder(
          faces,
          -0.63,
          0.05,
          0.40,
          plates[1],
          labelLeft: level == 4 ? "FITME" : null,
        );
        _addCylinder(
          faces,
          0.63,
          0.05,
          0.40,
          plates[1],
          labelRight: level == 4 ? "FITME" : null,
        );
      }
      if (level >= 5) {
        _addCylinder(faces, -0.68, 0.04, 0.40, plates[2]);
        _addCylinder(faces, 0.68, 0.04, 0.40, plates[2]);
        _addCylinder(faces, -0.73, 0.04, 0.40, plates[3], labelLeft: "FITME");
        _addCylinder(faces, 0.73, 0.04, 0.40, plates[3], labelRight: "FITME");
      }

      double outerSleeveStart = level == 2
          ? 0.59
          : (level == 3 ? 0.60 : (level == 4 ? 0.66 : 0.75));
      double sleeveLength = 0.95 - outerSleeveStart;
      double sleeveCenter = outerSleeveStart + (sleeveLength / 2);

      _addCylinder(faces, -sleeveCenter, sleeveLength, 0.05, bar);
      _addCylinder(faces, sleeveCenter, sleeveLength, 0.05, bar);
    }
    return faces;
  }
}

class FitMe3DModel extends StatefulWidget {
  final int level;
  final double angleX;
  final double angleY;
  final bool interactive;
  final bool autoRotate;
  final bool drawText;
  final bool drawWireframe;

  const FitMe3DModel({
    required this.level,
    this.angleX = -0.3,
    this.angleY = -0.5,
    this.interactive = true,
    this.autoRotate = true,
    this.drawText = true,
    this.drawWireframe = true,
    super.key,
  });

  @override
  State<FitMe3DModel> createState() => _FitMe3DModelState();
}

class _FitMe3DModelState extends State<FitMe3DModel>
    with SingleTickerProviderStateMixin {
  late double _angleX;
  late double _angleY;
  late List<Face> _faces;

  AnimationController? _idleCtrl;
  Animation<double>? _idleAnim;
  bool _dragging = false;

  double _dragStartX = 0;
  double _dragStartY = 0;
  double _angleXAtStart = 0;
  double _angleYAtStart = 0;

  @override
  void initState() {
    super.initState();
    _angleX = widget.angleX;
    _angleY = widget.angleY;
    _faces = True3DGeometry.build(widget.level);

    if (widget.autoRotate) {
      _idleCtrl = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 8),
      )..repeat(reverse: true);
      _idleAnim = Tween<double>(
        begin: widget.angleY - 0.25,
        end: widget.angleY + 0.25,
      ).animate(CurvedAnimation(parent: _idleCtrl!, curve: Curves.easeInOut));
    }
  }

  @override
  void didUpdateWidget(covariant FitMe3DModel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level) {
      _faces = True3DGeometry.build(widget.level);
    }
    if (!widget.interactive) {
      _angleX = widget.angleX;
      _angleY = widget.angleY;
    }
  }

  @override
  void dispose() {
    _idleCtrl?.dispose();
    super.dispose();
  }

  void _panStart(DragStartDetails d) {
    if (!widget.interactive) return;
    _dragging = true;
    _idleCtrl?.stop();
    _dragStartX = d.localPosition.dx;
    _dragStartY = d.localPosition.dy;
    _angleXAtStart = _angleX;
    _angleYAtStart = _angleY;
  }

  void _panUpdate(DragUpdateDetails d) {
    if (!widget.interactive) return;
    setState(() {
      _angleY = _angleYAtStart + (d.localPosition.dx - _dragStartX) * 0.015;
      _angleX = _angleXAtStart + (d.localPosition.dy - _dragStartY) * 0.015;
    });
  }

  void _panEnd(DragEndDetails _) {
    if (!widget.interactive) return;
    _dragging = false;
    _idleAnim = Tween<double>(
      begin: _angleY - 0.2,
      end: _angleY + 0.2,
    ).animate(CurvedAnimation(parent: _idleCtrl!, curve: Curves.easeInOut));
    _idleCtrl?.repeat(reverse: true);
  }

  @override
  Widget build(BuildContext context) {
    Widget paintWidget;

    // We MUST use an AnimatedBuilder if autoRotate is true, otherwise the frames never get drawn!
    if (widget.autoRotate && _idleAnim != null && !_dragging) {
      paintWidget = AnimatedBuilder(
        animation: _idleAnim!,
        builder: (context, child) {
          return CustomPaint(
            size: Size.infinite,
            painter: True3DPainter(
              faces: _faces,
              angleX: _angleX,
              angleY: _idleAnim!.value,
              drawText: widget.drawText,
              drawWireframe: widget.drawWireframe,
            ),
          );
        },
      );
    } else {
      paintWidget = CustomPaint(
        size: Size.infinite,
        painter: True3DPainter(
          faces: _faces,
          angleX: _angleX,
          angleY: _angleY,
          drawText: widget.drawText,
          drawWireframe: widget.drawWireframe,
        ),
      );
    }

    if (!widget.interactive) return paintWidget;

    return GestureDetector(
      onPanStart: _panStart,
      onPanUpdate: _panUpdate,
      onPanEnd: _panEnd,
      child: Container(color: Colors.transparent, child: paintWidget),
    );
  }
}

class True3DPainter extends CustomPainter {
  final List<Face> faces;
  final double angleX;
  final double angleY;
  final bool drawText;
  final bool drawWireframe;

  static final Map<String, TextPainter> _textCache = {};

  True3DPainter({
    required this.faces,
    required this.angleX,
    required this.angleY,
    required this.drawText,
    required this.drawWireframe,
  });

  V3 _rotate(V3 p) {
    double cosY = math.cos(angleY), sinY = math.sin(angleY);
    double x1 = p.x * cosY + p.z * sinY, z1 = -p.x * sinY + p.z * cosY;
    double cosX = math.cos(angleX), sinX = math.sin(angleX);
    double y2 = p.y * cosX - z1 * sinX, z2 = p.y * sinX + z1 * cosX;
    return V3(x1, y2, z2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    V3 lightDir = V3(-0.5, -1.0, -0.8);
    double lightLen = math.sqrt(
      lightDir.x * lightDir.x +
          lightDir.y * lightDir.y +
          lightDir.z * lightDir.z,
    );
    lightDir.x /= lightLen;
    lightDir.y /= lightLen;
    lightDir.z /= lightLen;

    List<Face> renderFaces = List.from(faces);

    for (var face in renderFaces) {
      for (int i = 0; i < face.vertices.length; i++) {
        face.projected[i] = _rotate(face.vertices[i]);
      }

      V3 p0 = face.projected[0], p1 = face.projected[1], p2 = face.projected[2];
      V3 u = V3(p1.x - p0.x, p1.y - p0.y, p1.z - p0.z);
      V3 v = V3(p2.x - p0.x, p2.y - p0.y, p2.z - p0.z);

      V3 normal = V3(
        u.y * v.z - u.z * v.y,
        u.z * v.x - u.x * v.z,
        u.x * v.y - u.y * v.x,
      );
      double nLen = math.sqrt(
        normal.x * normal.x + normal.y * normal.y + normal.z * normal.z,
      );
      if (nLen > 0) {
        normal.x /= nLen;
        normal.y /= nLen;
        normal.z /= nLen;
      }

      face.visible = normal.z <= 0;
      if (!face.visible) continue;

      double dot =
          -(normal.x * lightDir.x +
              normal.y * lightDir.y +
              normal.z * lightDir.z);
      // Shadowed faces dim the material; lit faces brighten it toward white
      // (a highlight) instead of clipping, so pale metals keep their hue.
      final light = dot.clamp(0.0, 1.0);
      final shade = 0.78 + 0.22 * light;
      final highlight = 0.30 * light * light;
      int ch(int c) => ((c * shade) + (255 - c * shade) * highlight)
          .round()
          .clamp(0, 255);
      final base = face.baseColor;
      face.renderColor = Color.fromARGB(
        255,
        ch((base.r * 255).round()),
        ch((base.g * 255).round()),
        ch((base.b * 255).round()),
      );

      double sumZ = 0;
      for (var v in face.projected) {
        sumZ += v.z;
      }
      face.centerZ = sumZ / face.projected.length;
    }

    renderFaces.removeWhere((f) => !f.visible);
    renderFaces.sort((a, b) => b.centerZ.compareTo(a.centerZ));

    final cx = size.width / 2;
    final cy = size.height / 2;
    final scale = size.width * 0.45;

    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = FixedColors.shadow.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    for (var face in renderFaces) {
      Path path = Path();
      path.moveTo(
        cx + face.projected[0].x * scale,
        cy + face.projected[0].y * scale,
      );
      for (int i = 1; i < face.projected.length; i++) {
        path.lineTo(
          cx + face.projected[i].x * scale,
          cy + face.projected[i].y * scale,
        );
      }
      path.close();

      fillPaint.color = face.renderColor;
      canvas.drawPath(path, fillPaint);
      if (drawWireframe) canvas.drawPath(path, strokePaint);

      if (drawText && face.label != null && face.radius != null) {
        double cxFace = 0, cyFace = 0;
        for (var v in face.projected) {
          cxFace += v.x;
          cyFace += v.y;
        }
        cxFace = cx + (cxFace / face.projected.length) * scale;
        cyFace = cy + (cyFace / face.projected.length) * scale;

        canvas.save();
        canvas.translate(cxFace, cyFace);
        double sx = math.max(0.01, math.sin(angleY).abs());
        double sy = math.max(0.01, math.cos(angleX).abs());
        canvas.scale(sx, sy);

        double pixelRadius = face.radius! * scale * 0.70;
        double fontSize = math.max(1.0, pixelRadius * 0.45);

        // Light materials (silver, platinum, diamond) get a dark label.
        final labelColor = face.baseColor.computeLuminance() > 0.45
            ? FixedColors.plateLabelDark
            : FixedColors.plateLabel;

        void drawArc(String text, bool isTop) {
          final totalAngle = math.pi * 0.65;
          final startAngle = isTop ? -totalAngle / 2 : totalAngle / 2;
          final endAngle = isTop ? totalAngle / 2 : -totalAngle / 2;

          for (int i = 0; i < text.length; i++) {
            final char = text[i];
            final fraction = text.length > 1 ? i / (text.length - 1) : 0.5;
            final angle = startAngle + fraction * (endAngle - startAngle);

            final cacheKey = '$char-${fontSize.round()}-${labelColor.toARGB32()}';
            TextPainter? tp = _textCache[cacheKey];
            if (tp == null) {
              tp = TextPainter(
                text: TextSpan(
                  text: char,
                  style: TextStyle(
                    color: labelColor,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Arial',
                  ),
                ),
                textDirection: TextDirection.ltr,
              )..layout();
              _textCache[cacheKey] = tp;
            }

            canvas.save();
            canvas.rotate(angle);
            canvas.translate(0, isTop ? -pixelRadius : pixelRadius);
            tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
            canvas.restore();
          }
        }

        drawArc(face.label!, true);
        drawArc(face.label!, false);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(True3DPainter old) =>
      old.angleX != angleX || old.angleY != angleY;
}

class _LevelProgressBar extends StatelessWidget {
  final ConsistencySnapshot snap;
  const _LevelProgressBar({required this.snap});

  @override
  Widget build(BuildContext context) {
    final level = snap.streakLevel;
    final progress = snap.levelProgress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.pill),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppTheme.surfaceSecondary,
            color: AppTheme.textPrimary,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: Space.s8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(level.efficiencyLabel, style: AppTheme.text.label),
            Text(
              '${(progress * 100).round()}%',
              style: AppTheme.text.label.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeights.semibold,
                fontFeatures: _tabular,
              ),
            ),
            Text(snap.nextLevelLabel, style: AppTheme.text.label),
          ],
        ),
      ],
    );
  }
}

class _WeeklyGrid extends StatelessWidget {
  final Set<String> hitDays;
  const _WeeklyGrid({required this.hitDays});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final cells = List.generate(28, (i) {
      final week = i ~/ 7, day = i % 7;
      final date = monday
          .subtract(Duration(days: (3 - week) * 7))
          .add(Duration(days: day));
      final key = FoodItem.dateFor(date);
      return (
        hit: hitDays.contains(key),
        isToday: FoodItem.dateFor(date) == FoodItem.dateFor(now),
      );
    });

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: dayLabels
              .map(
                (d) => SizedBox(
                  width: 36,
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: AppTheme.text.caption,
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: Space.s4),
        ...List.generate(
          4,
          (week) => Padding(
            padding: const EdgeInsets.only(bottom: Space.s4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(7, (day) {
                final cell = cells[week * 7 + day];
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cell.hit
                        ? AppTheme.accent
                        : AppTheme.surfaceSecondary,
                    borderRadius: BorderRadius.circular(Radii.sm),
                    border: cell.isToday
                        ? Border.all(color: AppTheme.textPrimary, width: 1.5)
                        : null,
                  ),
                  child: cell.hit
                      ? Icon(
                          Icons.check_rounded,
                          color: AppTheme.onAccent,
                          size: 16,
                        )
                      : null,
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressionLevels extends StatelessWidget {
  final int currentLevel;
  const _ProgressionLevels({required this.currentLevel});

  @override
  Widget build(BuildContext context) {
    return InsetGroup(
      separatorIndent: Space.s16 + 64 + Space.s12,
      children: StreakLevel.values.asMap().entries.map((entry) {
        final idx = entry.key, level = entry.value;
        final isUnlocked = currentLevel >= idx, isCurrent = currentLevel == idx;

        // From the level thresholds, so the list can't drift from the logic.
        final durationText = level == StreakLevel.maxLevel
            ? '${level.startDays}+ days'
            : '${level.startDays}–${StreakLevel.values[idx + 1].startDays - 1} days';

        final label = level.efficiencyLabel;

        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s16,
            vertical: Space.s12,
          ),
          child: Row(
            children: [
              ClipRect(
                child: SizedBox(
                  width: 64,
                  height: 36,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 300,
                      height: 120,
                      child: FitMe3DModel(
                        level: idx,
                        angleX: -0.2,
                        angleY: -0.4,
                        interactive: false,
                        autoRotate: false,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Space.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTheme.text.body.copyWith(
                        color: isUnlocked
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary,
                        fontWeight: FontWeights.medium,
                      ),
                    ),
                    Text(durationText, style: AppTheme.text.label),
                  ],
                ),
              ),
              if (isCurrent)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.s8,
                    vertical: Space.s2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSecondary,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                  child: Text(
                    'Current',
                    style: AppTheme.text.caption.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeights.semibold,
                    ),
                  ),
                )
              else if (isUnlocked)
                Icon(
                  Icons.check_rounded,
                  color: AppTheme.textSecondary,
                  size: 20,
                )
              else
                Icon(
                  Icons.lock_outline_rounded,
                  color: AppTheme.textDisabled,
                  size: 20,
                ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      leading: SizedBox(
        width: 20,
        child: Icon(icon, color: AppTheme.textSecondary, size: 18),
      ),
      title: label,
      trailing: Text(
        value,
        style: AppTheme.text.body.copyWith(
          color: AppTheme.textSecondary,
          fontFeatures: _tabular,
        ),
      ),
    );
  }
}

int _levelFor(int streak) => StreakTier.forStreak(streak).index;
