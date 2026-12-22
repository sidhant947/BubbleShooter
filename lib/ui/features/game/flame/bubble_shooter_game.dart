import 'dart:math' as math;
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:bubbleshooter/domain/models/app_skin.dart';
import 'package:bubbleshooter/domain/models/bubble.dart';
import 'package:bubbleshooter/domain/models/bubble_level.dart';
import 'package:bubbleshooter/domain/use_cases/bubble_grid_helper.dart';
import 'package:bubbleshooter/domain/use_cases/bubble_level_generator.dart';
import 'package:bubbleshooter/ui/core/services/sound_service.dart';
import 'package:bubbleshooter/ui/core/widgets/balloon_renderer.dart';

class BubbleShooterSnapshot {
  const BubbleShooterSnapshot({
    required this.grid,
    required this.cellKinds,
    required this.currentBubble,
    required this.nextBubble,
    required this.afterBubble,
    required this.shotsRemaining,
    required this.foulCount,
    required this.ceilingRowOffset,
    this.powerCharge = 0,
    this.readyPower = PowerShotType.none,
    this.zenMovesCount = 0,
    this.zenShiftParity = 0,
  });

  final Map<GridPosition, BubbleColor> grid;
  final Map<GridPosition, BubbleKind> cellKinds;
  final BubbleColor currentBubble;
  final BubbleColor nextBubble;
  final BubbleColor afterBubble;
  final int shotsRemaining;
  final int foulCount;
  final int ceilingRowOffset;
  final int powerCharge;
  final PowerShotType readyPower;
  final int zenMovesCount;
  final int zenShiftParity;
}

class PopEffect {
  PopEffect({
    required this.position,
    required this.color,
    required this.droplets,
    this.delay = 0.0,
    this.combo = 1,
    this.progress = 0.0,
    this.soundPlayed = false,
  });

  final Vector2 position;
  final BubbleColor color;
  final List<Vector2> droplets;
  double delay;
  final int combo;
  double progress;
  bool soundPlayed;
}

class FallingBalloon {
  FallingBalloon({
    required this.position,
    required this.velocity,
    required this.color,
    this.rotation = 0.0,
    this.angularVelocity = 0.0,
  });

  Vector2 position;
  Vector2 velocity;
  final BubbleColor color;
  double rotation;
  double angularVelocity;
}

class FloatingText {
  FloatingText({
    required this.position,
    required this.text,
    required this.color,
    this.progress = 0.0,
  });

  Vector2 position;
  final String text;
  final Color color;
  double progress;
}

class BubbleShooterFlameGame extends FlameGame with DragCallbacks, TapCallbacks {
  BubbleShooterFlameGame({
    required this.levelNumber,
    required this.skin,
    this.isZenMode = false,
    required this.onShotsChanged,
    required this.onLevelCleared,
    required this.onGameOver,
    required this.onHapticShoot,
    required this.onHapticPop,
    required this.onHapticBounce,
  });

  final int levelNumber;
  final bool isZenMode;
  AppSkin skin;
  final void Function(int shotsRemaining) onShotsChanged;
  final VoidCallback onLevelCleared;
  final void Function(String reason) onGameOver;
  final VoidCallback onHapticShoot;
  final VoidCallback onHapticPop;
  final VoidCallback onHapticBounce;

  late BubbleLevel level;
  final Map<GridPosition, BubbleColor> grid = {};
  final Map<GridPosition, BubbleKind> cellKinds = {};
  late BubbleColor currentBubble;
  late BubbleColor nextBubble;
  late BubbleColor afterBubble;

  int shotsRemaining = 35;
  int foulCount = 0;
  int zenMovesCount = 0;
  int zenShiftParity = 0;
  int ceilingRowOffset = 0;
  int comboStreak = 0;
  int powerCharge = 0;
  int _powerGrantCount = 0;
  PowerShotType readyPower = PowerShotType.none;
  PowerShotType activePower = PowerShotType.none;

  int get maxFoulsBeforeDrop {
    final cycle = (levelNumber - 1) % 5;
    return (5 - (cycle ~/ 2)).clamp(3, 6);
  }

  bool isGameOver = false;
  bool isGameWon = false;
  bool isShooting = false;
  bool isAiming = false;
  bool _isDragging = false;

  Vector2 aimDirection = Vector2(0, -1);
  Vector2? flyingPos;
  Vector2? flyingVel;
  BubbleColor? flyingColor;
  PowerShotType flyingPower = PowerShotType.none;

  final List<PopEffect> popEffects = [];
  final List<FallingBalloon> fallingBalloons = [];
  final List<FloatingText> floatingTexts = [];
  final List<BubbleShooterSnapshot> undoStack = [];
  final Map<GridPosition, Vector2> _cellOffsets = {};

  double _shakeTrauma = 0.0;
  double _hitStopTimer = 0.0;
  double _recoilAmount = 0.0;
  double _swapAnim = 0.0;
  double _bounceSquash = 0.0;
  double _pulseTime = 0.0;

  final math.Random random = math.Random();

  double get bubbleRadius => size.x / (BubbleGridHelper.defaultColumns * 2);
  double get rowHeight => BubbleGridHelper.getRowHeight(bubbleRadius);
  Vector2 get shooterPosition => Vector2(size.x / 2, size.y - bubbleRadius * 3.4);
  Vector2 get nextPreviewPosition =>
      Vector2(size.x / 2 - bubbleRadius * 3.5, size.y - bubbleRadius * 2.3);
  Vector2 get afterPreviewPosition =>
      Vector2(size.x / 2 - bubbleRadius * 6.2, size.y - bubbleRadius * 2.0);
  Vector2 get shotsIndicatorPosition =>
      Vector2(size.x / 2 + bubbleRadius * 3.5, size.y - bubbleRadius * 2.3);
  Vector2 get powerButtonPosition =>
      Vector2(size.x / 2 + bubbleRadius * 6.2, size.y - bubbleRadius * 2.0);
  static const int dangerRow = 16;
  double get dangerLineY => bubbleRadius + dangerRow * rowHeight;

  Rect get cancelRect => Rect.fromCenter(
        center: Offset(shooterPosition.x, (dangerLineY + shooterPosition.y) / 2),
        width: bubbleRadius * 5.0,
        height: bubbleRadius * 2.2,
      );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    startLevel(levelNumber);
  }

  @override
  void onRemove() {
    SoundService.dispose();
    super.onRemove();
  }

  void updateSkin(AppSkin newSkin) {
    skin = newSkin;
  }

  void startLevel(int lvlNum) {
    if (isZenMode) {
      level = BubbleLevelGenerator.generateZenLevel();
    } else {
      level = BubbleLevelGenerator.generateLevel(lvlNum);
    }
    grid.clear();
    grid.addAll(level.bubbles);
    cellKinds.clear();
    cellKinds.addAll(level.cellKinds);
    shotsRemaining = isZenMode ? 999999 : level.shots;
    foulCount = 0;
    zenMovesCount = 0;
    zenShiftParity = 0;
    ceilingRowOffset = 0;
    comboStreak = 0;
    powerCharge = 0;
    _powerGrantCount = 0;
    readyPower = PowerShotType.none;
    activePower = PowerShotType.none;
    isGameOver = false;
    isGameWon = false;
    isShooting = false;
    isAiming = false;
    flyingPos = null;
    flyingVel = null;
    flyingColor = null;
    flyingPower = PowerShotType.none;
    popEffects.clear();
    fallingBalloons.clear();
    floatingTexts.clear();
    undoStack.clear();
    _cellOffsets.clear();
    _shakeTrauma = 0.0;
    _hitStopTimer = 0.0;
    _recoilAmount = 0.0;
    _swapAnim = 0.0;
    _bounceSquash = 0.0;

    currentBubble = pickNextBubbleColor();
    nextBubble = pickNextBubbleColor();
    afterBubble = pickNextBubbleColor();

    onShotsChanged(shotsRemaining);
  }

  BubbleColor pickNextBubbleColor() {
    final matchableColors = <BubbleColor>{};
    for (final entry in grid.entries) {
      final kind = cellKinds[entry.key] ?? BubbleKind.normal;
      if (kind != BubbleKind.stone) {
        matchableColors.add(entry.value);
      }
    }
    if (matchableColors.isNotEmpty) {
      final list = matchableColors.toList();
      return list[random.nextInt(list.length)];
    }
    final remainingColors = grid.values.toSet().toList();
    if (remainingColors.isNotEmpty) {
      return remainingColors[random.nextInt(remainingColors.length)];
    }
    if (level.availableColors.isNotEmpty) {
      return level.availableColors[random.nextInt(level.availableColors.length)];
    }
    return BubbleColor.red;
  }

  void swapBubbles() {
    if (isShooting || isGameOver || isGameWon) return;
    final temp = currentBubble;
    currentBubble = nextBubble;
    nextBubble = temp;
    _swapAnim = 1.0;
    onHapticBounce();
    SoundService.playBounce();
  }

  bool canUndo() =>
      undoStack.isNotEmpty && !isShooting && !isGameOver && !isGameWon;

  void undo() {
    if (!canUndo()) return;
    final snapshot = undoStack.removeLast();
    grid.clear();
    grid.addAll(snapshot.grid);
    cellKinds.clear();
    cellKinds.addAll(snapshot.cellKinds);
    currentBubble = snapshot.currentBubble;
    nextBubble = snapshot.nextBubble;
    afterBubble = snapshot.afterBubble;
    shotsRemaining = snapshot.shotsRemaining;
    foulCount = snapshot.foulCount;
    zenMovesCount = snapshot.zenMovesCount;
    zenShiftParity = snapshot.zenShiftParity;
    ceilingRowOffset = snapshot.ceilingRowOffset;
    powerCharge = snapshot.powerCharge;
    readyPower = snapshot.readyPower;
    activePower = PowerShotType.none;
    isShooting = false;
    flyingPos = null;
    flyingVel = null;
    flyingPower = PowerShotType.none;
    _cellOffsets.clear();
    onShotsChanged(shotsRemaining);
    onHapticBounce();
    SoundService.playBounce();
  }

  void _recordSnapshot() {
    undoStack.add(
      BubbleShooterSnapshot(
        grid: Map.from(grid),
        cellKinds: Map.from(cellKinds),
        currentBubble: currentBubble,
        nextBubble: nextBubble,
        afterBubble: afterBubble,
        shotsRemaining: shotsRemaining,
        foulCount: foulCount,
        ceilingRowOffset: ceilingRowOffset,
        powerCharge: powerCharge,
        readyPower: readyPower,
        zenMovesCount: zenMovesCount,
        zenShiftParity: zenShiftParity,
      ),
    );
    if (undoStack.length > 20) {
      undoStack.removeAt(0);
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _isDragging = true;
    if (isShooting || isGameOver || isGameWon) return;
    _updateAim(event.localPosition);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (isShooting || isGameOver || isGameWon) return;
    _updateAim(event.localEndPosition);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (isShooting || isGameOver || isGameWon) return;
    if (isAiming) {
      _shoot();
    }
    isAiming = false;
    _isDragging = false;
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    isAiming = false;
    _isDragging = false;
  }

  void togglePowerShot() {
    if (isShooting || isGameOver || isGameWon) return;
    if (readyPower == PowerShotType.none) return;
    activePower = activePower == PowerShotType.none
        ? readyPower
        : PowerShotType.none;
    _swapAnim = 1.0;
    onHapticBounce();
    SoundService.playBounce();
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    if (isShooting || isGameOver || isGameWon) return;
    final tapPos = event.localPosition;
    if ((tapPos - nextPreviewPosition).length <= bubbleRadius * 1.8) {
      swapBubbles();
      return;
    }
    if ((tapPos - powerButtonPosition).length <= bubbleRadius * 1.6) {
      togglePowerShot();
      return;
    }
    if (cancelRect.contains(Offset(tapPos.x, tapPos.y))) {
      isAiming = false;
      return;
    }
    _updateAim(tapPos);
  }

  @override
  void onTapUp(TapUpEvent event) {
    super.onTapUp(event);
    if (_isDragging || isShooting || isGameOver || isGameWon) return;
    if (isAiming) {
      _shoot();
    }
    isAiming = false;
  }

  void _updateAim(Vector2 targetPos) {
    if (cancelRect.contains(Offset(targetPos.x, targetPos.y))) {
      isAiming = false;
      return;
    }

    final diff = targetPos - shooterPosition;
    if (diff.y >= -8) {
      isAiming = false;
      return;
    }
    var dir = diff.normalized();
    if (dir.y > -0.12) {
      final sign = dir.x == 0 ? 1.0 : dir.x.sign;
      dir = Vector2(sign * math.sqrt(1 - 0.12 * 0.12), -0.12);
    }
    aimDirection = dir;
    isAiming = true;
  }

  void _shoot() {
    _recordSnapshot();
    flyingPos = shooterPosition.clone();
    const speed = 2050.0;
    flyingVel = aimDirection * speed;
    flyingColor = currentBubble;
    flyingPower = activePower;
    if (activePower != PowerShotType.none) {
      activePower = PowerShotType.none;
      readyPower = PowerShotType.none;
      powerCharge = 0;
    }
    isShooting = true;
    _recoilAmount = 1.0;

    if (!isZenMode) {
      shotsRemaining--;
      onShotsChanged(shotsRemaining);
    }
    onHapticShoot();
    SoundService.playShoot();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime += dt;

    if (_hitStopTimer > 0) {
      _hitStopTimer = math.max(0.0, _hitStopTimer - dt);
      return;
    }

    _shakeTrauma = math.max(0.0, _shakeTrauma - dt * 2.8);
    _recoilAmount = math.max(0.0, _recoilAmount - dt * 7.5);
    _swapAnim = math.max(0.0, _swapAnim - dt * 6.0);
    _bounceSquash = math.max(0.0, _bounceSquash - dt * 8.0);

    if (_cellOffsets.isNotEmpty) {
      final decay = math.exp(-14.0 * dt);
      final toRemove = <GridPosition>[];
      for (final entry in _cellOffsets.entries) {
        entry.value.scale(decay);
        if (entry.value.length2 < 0.04) {
          toRemove.add(entry.key);
        }
      }
      for (final k in toRemove) {
        _cellOffsets.remove(k);
      }
    }

    for (int i = popEffects.length - 1; i >= 0; i--) {
      final pop = popEffects[i];
      if (pop.delay > 0) {
        pop.delay -= dt;
        continue;
      }
      if (!pop.soundPlayed) {
        pop.soundPlayed = true;
        SoundService.playPop(combo: pop.combo);
      }
      pop.progress += dt * 3.4;
      if (pop.progress >= 1.0) {
        popEffects.removeAt(i);
      }
    }

    for (int i = fallingBalloons.length - 1; i >= 0; i--) {
      final b = fallingBalloons[i];
      b.velocity.y += 1200 * dt;
      b.position += b.velocity * dt;
      b.rotation += b.angularVelocity * dt;
      if (b.position.y > size.y + 100) {
        fallingBalloons.removeAt(i);
      }
    }

    for (int i = floatingTexts.length - 1; i >= 0; i--) {
      final ft = floatingTexts[i];
      ft.progress += dt * 1.15;
      ft.position.y -= 48 * dt;
      if (ft.progress >= 1.0) {
        floatingTexts.removeAt(i);
      }
    }

    if (isShooting && flyingPos != null && flyingVel != null) {
      _updateFlyingBubble(dt);
    }
  }

  void _updateFlyingBubble(double dt) {
    final pos = flyingPos!;
    final vel = flyingVel!;
    final r = bubbleRadius;

    pos.x += vel.x * dt;
    pos.y += vel.y * dt;

    if (pos.x - r <= 0) {
      pos.x = r;
      vel.x = -vel.x;
      _bounceSquash = 1.0;
      onHapticBounce();
      SoundService.playBounce();
    } else if (pos.x + r >= size.x) {
      pos.x = size.x - r;
      vel.x = -vel.x;
      _bounceSquash = 1.0;
      onHapticBounce();
      SoundService.playBounce();
    }

    final currentCeilingY = ceilingRowOffset * rowHeight + r;
    if (pos.y - r <= currentCeilingY) {
      pos.y = currentCeilingY;
      _landBubble(impactPoint: Offset(pos.x, pos.y), hitCell: null);
      return;
    }

    GridPosition? closestHit;
    double closestDist = double.infinity;

    for (final entry in grid.entries) {
      final center = BubbleGridHelper.getCellCenter(
        row: entry.key.row,
        col: entry.key.col,
        radius: r,
        rowOffset: ceilingRowOffset,
      );
      final dist = (Offset(pos.x, pos.y) - center).distance;
      if (dist <= r * 1.85 && dist < closestDist) {
        closestDist = dist;
        closestHit = entry.key;
      }
    }

    if (closestHit != null) {
      _landBubble(
        impactPoint: Offset(pos.x, pos.y),
        hitCell: closestHit,
        flyingVelocity: Offset(vel.x, vel.y),
      );
    }
  }

  void _applyImpactWobble(GridPosition origin) {
    final originCenter = BubbleGridHelper.getCellCenter(
      row: origin.row,
      col: origin.col,
      radius: bubbleRadius,
      rowOffset: ceilingRowOffset,
    );
    final originVec = Vector2(originCenter.dx, originCenter.dy);

    for (final pos in grid.keys) {
      final dRow = (pos.row - origin.row).abs();
      final dCol = (pos.col - origin.col).abs();
      if (dRow <= 2 && dCol <= 2) {
        final center = BubbleGridHelper.getCellCenter(
          row: pos.row,
          col: pos.col,
          radius: bubbleRadius,
          rowOffset: ceilingRowOffset,
        );
        final delta = Vector2(center.dx, center.dy) - originVec;
        final dist = delta.length;
        if (dist > 0.1 && dist < bubbleRadius * 4.5) {
          final strength = (1.0 - dist / (bubbleRadius * 4.5)) * bubbleRadius * 0.24;
          _cellOffsets[pos] = delta.normalized() * strength;
        }
      }
    }
  }

  List<Vector2> _makeDroplets() {
    return List.generate(7, (i) {
      final angle = (i / 7) * 2 * math.pi + (random.nextDouble() - 0.5) * 0.4;
      final speed = 1.3 + random.nextDouble() * 1.1;
      return Vector2(math.cos(angle) * speed, math.sin(angle) * speed);
    });
  }

  void _landBubble({
    required Offset impactPoint,
    GridPosition? hitCell,
    Offset? flyingVelocity,
  }) {
    final landingPos = BubbleGridHelper.findClosestEmptyCell(
      impactPoint: impactPoint,
      grid: grid,
      radius: bubbleRadius,
      baseColumns: BubbleGridHelper.defaultColumns,
      maxRows: 18,
      rowOffset: ceilingRowOffset,
      hitCell: hitCell,
      flyingVelocity: flyingVelocity,
    );

    final shotColor = flyingColor!;
    final shotPower = flyingPower;
    grid[landingPos] = shotColor;
    flyingPos = null;
    flyingVel = null;
    flyingColor = null;
    flyingPower = PowerShotType.none;

    _applyImpactWobble(landingPos);

    final Set<GridPosition> matches;
    if (shotPower == PowerShotType.bomb) {
      matches = {
        landingPos,
        ...BubbleGridHelper.getNeighbors(
          pos: landingPos,
          baseColumns: BubbleGridHelper.defaultColumns,
          maxRows: 18,
          rowOffset: ceilingRowOffset,
        ).where((n) => grid.containsKey(n)),
      };
    } else if (shotPower == PowerShotType.rainbow) {
      final rainbowMatches = <GridPosition>{landingPos};
      final neighbors = BubbleGridHelper.getNeighbors(
        pos: landingPos,
        baseColumns: BubbleGridHelper.defaultColumns,
        maxRows: 18,
        rowOffset: ceilingRowOffset,
      );
      for (final n in neighbors) {
        final nKind = cellKinds[n] ?? BubbleKind.normal;
        if (grid.containsKey(n) &&
            nKind != BubbleKind.stone &&
            nKind != BubbleKind.iced) {
          final cluster = BubbleGridHelper.findConnectedSameColor(
            start: n,
            grid: grid,
            cellKinds: cellKinds,
            baseColumns: BubbleGridHelper.defaultColumns,
            maxRows: 18,
            rowOffset: ceilingRowOffset,
          );
          if (cluster.length >= 2) {
            rainbowMatches.addAll(cluster);
          }
        }
      }
      matches = rainbowMatches.length >= 3 ? rainbowMatches : {};
    } else {
      matches = BubbleGridHelper.findConnectedSameColor(
        start: landingPos,
        grid: grid,
        cellKinds: cellKinds,
        baseColumns: BubbleGridHelper.defaultColumns,
        maxRows: 18,
        rowOffset: ceilingRowOffset,
      );
    }

    if (matches.isNotEmpty && (shotPower == PowerShotType.bomb || matches.length >= 3)) {
      final toPop = Set<GridPosition>.from(matches);
      final bombQueue = toPop
          .where((p) => cellKinds[p] == BubbleKind.bomb)
          .toList();

      for (final p in matches) {
        for (final n in BubbleGridHelper.getNeighbors(
          pos: p,
          baseColumns: BubbleGridHelper.defaultColumns,
          maxRows: 18,
          rowOffset: ceilingRowOffset,
        )) {
          if (cellKinds[n] == BubbleKind.bomb && !bombQueue.contains(n)) {
            bombQueue.add(n);
            toPop.add(n);
          }
        }
      }

      while (bombQueue.isNotEmpty) {
        final bPos = bombQueue.removeAt(0);
        for (final n in BubbleGridHelper.getNeighbors(
          pos: bPos,
          baseColumns: BubbleGridHelper.defaultColumns,
          maxRows: 18,
          rowOffset: ceilingRowOffset,
        )) {
          if (grid.containsKey(n) && !toPop.contains(n)) {
            toPop.add(n);
            if (cellKinds[n] == BubbleKind.bomb) {
              bombQueue.add(n);
            }
          }
        }
      }

      final icedToCrack = <GridPosition>{};
      for (final p in toPop) {
        for (final n in BubbleGridHelper.getNeighbors(
          pos: p,
          baseColumns: BubbleGridHelper.defaultColumns,
          maxRows: 18,
          rowOffset: ceilingRowOffset,
        )) {
          if (!toPop.contains(n) && cellKinds[n] == BubbleKind.iced) {
            icedToCrack.add(n);
          }
        }
      }

      for (final icePos in icedToCrack) {
        cellKinds.remove(icePos);
        final c = BubbleGridHelper.getCellCenter(
          row: icePos.row,
          col: icePos.col,
          radius: bubbleRadius,
          rowOffset: ceilingRowOffset,
        );
        popEffects.add(
          PopEffect(
            position: Vector2(c.dx, c.dy),
            color: BubbleColor.cyan,
            droplets: _makeDroplets(),
            combo: comboStreak + 1,
          ),
        );
      }

      comboStreak++;
      final landingCenter = BubbleGridHelper.getCellCenter(
        row: landingPos.row,
        col: landingPos.col,
        radius: bubbleRadius,
        rowOffset: ceilingRowOffset,
      );

      final sortedMatches = toPop.toList()
        ..sort((a, b) {
          final da = (a.row - landingPos.row).abs() + (a.col - landingPos.col).abs();
          final db = (b.row - landingPos.row).abs() + (b.col - landingPos.col).abs();
          return da.compareTo(db);
        });

      Vector2 centroid = Vector2.zero();
      for (int i = 0; i < sortedMatches.length; i++) {
        final m = sortedMatches[i];
        final center = BubbleGridHelper.getCellCenter(
          row: m.row,
          col: m.col,
          radius: bubbleRadius,
          rowOffset: ceilingRowOffset,
        );
        final posVec = Vector2(center.dx, center.dy);
        centroid += posVec;
        popEffects.add(
          PopEffect(
            position: posVec,
            color: grid[m]!,
            droplets: _makeDroplets(),
            delay: i * 0.028,
            combo: comboStreak + (i ~/ 2),
          ),
        );
        grid.remove(m);
        cellKinds.remove(m);
      }
      centroid /= sortedMatches.length.toDouble();

      final floating = BubbleGridHelper.findFloatingBubbles(
        grid: grid,
        baseColumns: BubbleGridHelper.defaultColumns,
        maxRows: 18,
        rowOffset: ceilingRowOffset,
      );

      for (final f in floating) {
        final center = BubbleGridHelper.getCellCenter(
          row: f.row,
          col: f.col,
          radius: bubbleRadius,
          rowOffset: ceilingRowOffset,
        );
        final color = grid.remove(f)!;
        cellKinds.remove(f);
        fallingBalloons.add(
          FallingBalloon(
            position: Vector2(center.dx, center.dy),
            velocity: Vector2(
              (random.nextDouble() - 0.5) * 340,
              -140 - random.nextDouble() * 160,
            ),
            color: color,
            angularVelocity: (random.nextDouble() - 0.5) * 6.0,
          ),
        );
      }

      final totalCleared = sortedMatches.length + floating.length;
      _shakeTrauma = (0.18 + totalCleared * 0.045).clamp(0.18, 0.75);
      if (totalCleared >= 6) {
        _hitStopTimer = 0.035;
      }

      if (readyPower == PowerShotType.none && shotPower == PowerShotType.none) {
        powerCharge = (powerCharge + 1 + (floating.length >= 3 ? 1 : 0)).clamp(0, 3);
        if (powerCharge >= 3) {
          _powerGrantCount++;
          readyPower = _powerGrantCount.isOdd
              ? PowerShotType.bomb
              : PowerShotType.rainbow;
        }
      }

      if (floating.isNotEmpty || shotPower == PowerShotType.bomb) {
        SoundService.playDrop();
      }

      if (comboStreak >= 2 || totalCleared >= 5) {
        final label = totalCleared >= 7
            ? 'MEGA ${comboStreak}x!'
            : (floating.isNotEmpty
                ? 'DROP +${floating.length}!'
                : '${comboStreak}x STREAK!');
        floatingTexts.add(
          FloatingText(
            position: centroid.length2 > 0
                ? centroid
                : Vector2(landingCenter.dx, landingCenter.dy),
            text: label,
            color: skin.primaryColor,
          ),
        );
      }

      onHapticPop();
    } else {
      comboStreak = 0;
      _shakeTrauma = math.max(_shakeTrauma, 0.08);
      if (!isZenMode) {
        foulCount++;
        if (foulCount >= maxFoulsBeforeDrop) {
          foulCount = 0;
          _shiftGridDown();
        }
      }
    }

    if (isZenMode) {
      zenMovesCount++;
      if (zenMovesCount >= 5) {
        zenMovesCount = 0;
        _pushNewZenRow();
      }
    }

    _checkDangerLineAndEndStates();

    currentBubble = nextBubble;
    nextBubble = afterBubble;
    afterBubble = pickNextBubbleColor();
    isShooting = false;
  }

  void _pushNewZenRow() {
    final entries = Map<GridPosition, BubbleColor>.from(grid);
    grid.clear();
    for (final entry in entries.entries) {
      grid[GridPosition(entry.key.row + 2, entry.key.col)] = entry.value;
    }
    final kindEntries = Map<GridPosition, BubbleKind>.from(cellKinds);
    cellKinds.clear();
    for (final entry in kindEntries.entries) {
      cellKinds[GridPosition(entry.key.row + 2, entry.key.col)] = entry.value;
    }

    final allColors = List<BubbleColor>.from(BubbleColor.values);
    for (int r = 1; r >= 0; r--) {
      final cols = BubbleGridHelper.getColsInRow(
        r,
        BubbleGridHelper.defaultColumns,
        0,
      );
      for (int c = 0; c < cols; c++) {
        final pos = GridPosition(r, c);
        final belowColor = grid[GridPosition(r + 1, c)];
        if (belowColor != null && random.nextDouble() < 0.6) {
          grid[pos] = belowColor;
        } else {
          grid[pos] = allColors[random.nextInt(allColors.length)];
        }
      }
    }

    onHapticBounce();
    SoundService.playBounce();
  }

  void _shiftGridDown() {
    ceilingRowOffset++;
    final entries = Map<GridPosition, BubbleColor>.from(grid);
    grid.clear();
    for (final entry in entries.entries) {
      grid[GridPosition(entry.key.row + 1, entry.key.col)] = entry.value;
    }
    final kindEntries = Map<GridPosition, BubbleKind>.from(cellKinds);
    cellKinds.clear();
    for (final entry in kindEntries.entries) {
      cellKinds[GridPosition(entry.key.row + 1, entry.key.col)] = entry.value;
    }

    _shakeTrauma = math.max(_shakeTrauma, 0.25);
    onHapticBounce();
    SoundService.playBounce();
  }

  void _checkDangerLineAndEndStates() {
    bool reachedDanger = false;
    for (final pos in grid.keys) {
      if (pos.row >= dangerRow + ceilingRowOffset) {
        reachedDanger = true;
        break;
      }
    }

    if (reachedDanger) {
      isGameOver = true;
      SoundService.playGameOver();
      onGameOver('Bubbles reached the danger line!');
    } else if (grid.isEmpty) {
      if (isZenMode) {
        final freshLevel = BubbleLevelGenerator.generateZenLevel();
        grid.addAll(freshLevel.bubbles);
        SoundService.playDrop();
      } else {
        isGameWon = true;
        SoundService.playWin();
        onLevelCleared();
      }
    } else if (!isZenMode && shotsRemaining <= 0 && !isGameOver && !isGameWon) {
      isGameOver = true;
      SoundService.playGameOver();
      onGameOver('Out of shots!');
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    canvas.save();
    if (_shakeTrauma > 0.001) {
      final shake = _shakeTrauma * _shakeTrauma * bubbleRadius * 0.45;
      final dx = (random.nextDouble() * 2 - 1) * shake;
      final dy = (random.nextDouble() * 2 - 1) * shake;
      canvas.translate(dx, dy);
    }

    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.4),
        radius: 1.2,
        colors: skin.bgGradient,
      ).createShader(Rect.fromLTWH(0, 0, size.x, size.y));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), bgPaint);

    final currentCeilingY = ceilingRowOffset * rowHeight + 1.5;
    final ceilingPaint = Paint()
      ..color = skin.primaryColor.withValues(alpha: 0.6)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, currentCeilingY),
      Offset(size.x, currentCeilingY),
      ceilingPaint,
    );

    int maxRow = 0;
    for (final pos in grid.keys) {
      if (pos.row > maxRow) maxRow = pos.row;
    }
    final nearDanger = maxRow >= dangerRow - 2 + ceilingRowOffset;
    final dangerPulse = nearDanger
        ? 0.45 + 0.4 * (0.5 + 0.5 * math.sin(_pulseTime * 7.0))
        : 0.32;

    final dangerPaint = Paint()
      ..color = Colors.redAccent.withValues(alpha: dangerPulse)
      ..strokeWidth = nearDanger ? 2.2 : 1.5
      ..style = PaintingStyle.stroke;
    double dDashX = 0;
    while (dDashX < size.x) {
      canvas.drawLine(
        Offset(dDashX, dangerLineY),
        Offset(math.min(dDashX + 8, size.x), dangerLineY),
        dangerPaint,
      );
      dDashX += 16;
    }

    if (isAiming && !isShooting && !isGameOver && !isGameWon) {
      final rRect = RRect.fromRectAndRadius(
        cancelRect,
        const Radius.circular(14),
      );
      final cancelRectPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(rRect, cancelRectPaint);

      final cancelBorderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawRRect(rRect, cancelBorderPaint);

      final cancelTextSpan = TextSpan(
        text: 'CANCEL SHOOT',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.45),
          fontSize: bubbleRadius * 0.42,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      );
      final cancelTextPainter = TextPainter(
        text: cancelTextSpan,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      );
      cancelTextPainter.layout();
      cancelTextPainter.paint(
        canvas,
        Offset(
          cancelRect.center.dx - cancelTextPainter.width / 2,
          cancelRect.center.dy - cancelTextPainter.height / 2,
        ),
      );
    }

    for (final entry in grid.entries) {
      final center = BubbleGridHelper.getCellCenter(
        row: entry.key.row,
        col: entry.key.col,
        radius: bubbleRadius,
        rowOffset: ceilingRowOffset,
      );
      final wobble = _cellOffsets[entry.key];
      final drawCenter = wobble != null
          ? Offset(center.dx + wobble.x, center.dy + wobble.y)
          : center;
      BalloonRenderer.renderBalloon(
        canvas: canvas,
        center: drawCenter,
        radius: bubbleRadius * 0.94,
        color: entry.value,
        kind: cellKinds[entry.key] ?? BubbleKind.normal,
      );
    }

    for (final b in fallingBalloons) {
      canvas.save();
      canvas.translate(b.position.x, b.position.y);
      canvas.rotate(b.rotation);
      BalloonRenderer.renderBalloon(
        canvas: canvas,
        center: Offset.zero,
        radius: bubbleRadius * 0.94,
        color: b.color,
      );
      canvas.restore();
    }

    for (final pop in popEffects) {
      if (pop.delay <= 0) {
        _renderPopEffect(canvas, pop);
      }
    }

    if (isAiming && !isShooting && !isGameOver && !isGameWon) {
      _renderTrajectory(canvas);
    }

    if (flyingPos != null && flyingColor != null) {
      canvas.save();
      canvas.translate(flyingPos!.x, flyingPos!.y);
      if (flyingVel != null && flyingVel!.length2 > 1) {
        final angle = math.atan2(flyingVel!.y, flyingVel!.x);
        canvas.rotate(angle);
        final squash = _bounceSquash * 0.14;
        canvas.scale(1.08 - squash, 0.92 + squash);
        canvas.rotate(-angle);
      }
      BalloonRenderer.renderBalloon(
        canvas: canvas,
        center: Offset.zero,
        radius: bubbleRadius * 0.94,
        color: flyingColor!,
        power: flyingPower,
      );
      canvas.restore();
    }

    _renderShooter(canvas);

    for (final ft in floatingTexts) {
      _renderFloatingText(canvas, ft);
    }

    canvas.restore();
  }

  void _renderPopEffect(Canvas canvas, PopEffect pop) {
    final ringRadius = bubbleRadius * (0.8 + pop.progress * 1.9);
    final alpha = (1.0 - pop.progress).clamp(0.0, 1.0);

    final ringPaint = Paint()
      ..color = pop.color.lightColor.withValues(alpha: alpha * 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, 3.8 * (1.0 - pop.progress));
    canvas.drawCircle(
      Offset(pop.position.x, pop.position.y),
      ringRadius,
      ringPaint,
    );

    final dropletPaint = Paint()
      ..color = pop.color.color.withValues(alpha: alpha)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < pop.droplets.length; i++) {
      final d = pop.droplets[i];
      final dist = bubbleRadius * (0.6 + pop.progress * 2.4);
      final sx = pop.position.x + d.x * dist;
      final sy = pop.position.y + d.y * dist + pop.progress * pop.progress * 14;
      canvas.drawCircle(
        Offset(sx, sy),
        math.max(0.8, 3.6 * (1.0 - pop.progress)),
        dropletPaint,
      );
    }
  }

  void _renderFloatingText(Canvas canvas, FloatingText ft) {
    final alpha = (1.0 - ft.progress).clamp(0.0, 1.0);
    final scale = ft.progress < 0.2 ? 0.7 + (ft.progress / 0.2) * 0.4 : 1.1;

    final span = TextSpan(
      text: ft.text,
      style: TextStyle(
        color: ft.color.withValues(alpha: alpha),
        fontSize: bubbleRadius * 0.95,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.6,
        shadows: [
          Shadow(
            color: Colors.black.withValues(alpha: alpha * 0.7),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
    final painter = TextPainter(
      text: span,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();

    canvas.save();
    canvas.translate(ft.position.x, ft.position.y);
    canvas.scale(scale);
    painter.paint(
      canvas,
      Offset(-painter.width / 2, -painter.height / 2),
    );
    canvas.restore();
  }

  void _renderTrajectory(Canvas canvas) {
    var p = shooterPosition.clone();
    var d = aimDirection.clone();
    final r = bubbleRadius;

    final dotPaint = Paint()
      ..color = currentBubble.lightColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    final bouncePaint = Paint()
      ..color = currentBubble.lightColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final maxBounces = (levelNumber <= 3 || isZenMode) ? 2 : 1;
    final fadeAim = levelNumber >= 8 && !isZenMode;
    int bounces = 0;
    Vector2? targetLanding;
    GridPosition? predictedCell;
    Vector2? lastDir;
    final currentCeilingY = ceilingRowOffset * rowHeight;

    while (bounces <= maxBounces && targetLanding == null) {
      double tMin = double.infinity;
      bool hitWall = false;
      GridPosition? hitGrid;

      if (d.x < -0.001) {
        final tLeft = (r - p.x) / d.x;
        if (tLeft > 0.001 && tLeft < tMin) {
          tMin = tLeft;
          hitWall = true;
        }
      } else if (d.x > 0.001) {
        final tRight = (size.x - r - p.x) / d.x;
        if (tRight > 0.001 && tRight < tMin) {
          tMin = tRight;
          hitWall = true;
        }
      }

      if (d.y < -0.001) {
        final tCeiling = (currentCeilingY + r - p.y) / d.y;
        if (tCeiling > 0.001 && tCeiling < tMin) {
          tMin = tCeiling;
          hitWall = false;
          hitGrid = null;
        }
      }

      for (final entry in grid.entries) {
        final center = BubbleGridHelper.getCellCenter(
          row: entry.key.row,
          col: entry.key.col,
          radius: r,
          rowOffset: ceilingRowOffset,
        );
        final c = Vector2(center.dx, center.dy);
        final v = c - p;
        final proj = v.dot(d);
        if (proj > 0.001) {
          final perp2 = v.length2 - proj * proj;
          final radiusSum = r * 1.84;
          if (perp2 <= radiusSum * radiusSum) {
            final tBubble =
                proj - math.sqrt(math.max(0.0, radiusSum * radiusSum - perp2));
            if (tBubble > 0.001 && tBubble < tMin) {
              tMin = tBubble;
              hitWall = false;
              hitGrid = entry.key;
            }
          }
        }
      }

      if (tMin.isInfinite) break;

      const stepDist = 16.0;
      final dotsCount = (tMin / stepDist).floor();
      final maxVisibleDots = fadeAim && bounces > 0 ? 10 : dotsCount;
      for (int i = 1; i <= math.min(dotsCount, maxVisibleDots); i++) {
        final dotPos = p + d * (i * stepDist);
        final dotRadius = (i % 2 == 0) ? 2.8 : 3.6;
        if (fadeAim && bounces > 0) {
          final alpha = (1.0 - i / (maxVisibleDots + 1)).clamp(0.15, 0.85);
          canvas.drawCircle(
            Offset(dotPos.x, dotPos.y),
            dotRadius,
            Paint()..color = currentBubble.lightColor.withValues(alpha: alpha),
          );
        } else {
          canvas.drawCircle(Offset(dotPos.x, dotPos.y), dotRadius, dotPaint);
        }
      }

      final hitPoint = p + d * tMin;
      lastDir = d.clone();

      if (hitWall) {
        canvas.drawCircle(Offset(hitPoint.x, hitPoint.y), r * 0.45, bouncePaint);
        p = hitPoint;
        d = Vector2(-d.x, d.y);
        bounces++;
      } else {
        targetLanding = hitPoint;
        predictedCell = BubbleGridHelper.findClosestEmptyCell(
          impactPoint: Offset(hitPoint.x, hitPoint.y),
          grid: grid,
          radius: r,
          hitCell: hitGrid,
          flyingVelocity: Offset(lastDir.x, lastDir.y),
          maxRows: level.maxRows,
          rowOffset: ceilingRowOffset,
        );
        break;
      }
    }

    if (predictedCell != null) {
      final cellCenter = BubbleGridHelper.getCellCenter(
        row: predictedCell.row,
        col: predictedCell.col,
        radius: r,
        rowOffset: ceilingRowOffset,
      );
      final pulse = 0.92 + 0.08 * math.sin(_pulseTime * 9.0);

      final ghostPaint = Paint()
        ..color = currentBubble.color.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(cellCenter, r * 0.94 * pulse, ghostPaint);

      final ghostRing = Paint()
        ..color = currentBubble.lightColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      canvas.drawCircle(cellCenter, r * 0.94 * pulse, ghostRing);

      final targetCrossPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(cellCenter.dx - r * 0.3, cellCenter.dy),
        Offset(cellCenter.dx + r * 0.3, cellCenter.dy),
        targetCrossPaint,
      );
      canvas.drawLine(
        Offset(cellCenter.dx, cellCenter.dy - r * 0.3),
        Offset(cellCenter.dx, cellCenter.dy + r * 0.3),
        targetCrossPaint,
      );
    }
  }

  void _renderShooter(Canvas canvas) {
    final recoilOffset = aimDirection * (-_recoilAmount * bubbleRadius * 0.28);
    final sx = shooterPosition.x + recoilOffset.x;
    final sy = shooterPosition.y + recoilOffset.y;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(Offset(sx, sy + 3), bubbleRadius * 1.65, shadowPaint);

    final pedestalPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.3),
        radius: 0.9,
        colors: [
          skin.surfaceColor,
          skin.primaryColor.withValues(alpha: 0.4),
          const Color(0xFF0F1015),
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(sx, sy), radius: bubbleRadius * 1.65),
      );
    canvas.drawCircle(Offset(sx, sy), bubbleRadius * 1.65, pedestalPaint);

    final pedestalBorder = Paint()
      ..color = skin.accentColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(Offset(sx, sy), bubbleRadius * 1.65, pedestalBorder);

    final innerRingPaint = Paint()
      ..color = skin.primaryColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(sx, sy), bubbleRadius * 1.25, innerRingPaint);

    canvas.save();
    canvas.translate(sx, sy);
    final angle = math.atan2(aimDirection.y, aimDirection.x) + math.pi / 2;
    canvas.rotate(angle);

    final railPaint = Paint()
      ..color = skin.primaryColor.withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;

    final railLeft = Path()
      ..moveTo(-bubbleRadius * 1.15, -bubbleRadius * 0.2)
      ..lineTo(-bubbleRadius * 0.75, -bubbleRadius * 1.45)
      ..lineTo(-bubbleRadius * 0.55, -bubbleRadius * 1.35)
      ..lineTo(-bubbleRadius * 0.95, -bubbleRadius * 0.1)
      ..close();
    canvas.drawPath(railLeft, railPaint);

    final railRight = Path()
      ..moveTo(bubbleRadius * 1.15, -bubbleRadius * 0.2)
      ..lineTo(bubbleRadius * 0.75, -bubbleRadius * 1.45)
      ..lineTo(bubbleRadius * 0.55, -bubbleRadius * 1.35)
      ..lineTo(bubbleRadius * 0.95, -bubbleRadius * 0.1)
      ..close();
    canvas.drawPath(railRight, railPaint);

    final arrowTip = Path()
      ..moveTo(0, -bubbleRadius * 1.7)
      ..lineTo(-bubbleRadius * 0.35, -bubbleRadius * 1.15)
      ..lineTo(bubbleRadius * 0.35, -bubbleRadius * 1.15)
      ..close();
    final arrowPaint = Paint()
      ..color = currentBubble.lightColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(arrowTip, arrowPaint);

    canvas.restore();

    final launchGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          currentBubble.lightColor.withValues(alpha: 0.35),
          currentBubble.color.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(sx, sy), radius: bubbleRadius * 1.3),
      );
    canvas.drawCircle(Offset(sx, sy), bubbleRadius * 1.3, launchGlow);

    final swapScale = 1.0 + _swapAnim * 0.16;
    BalloonRenderer.renderBalloon(
      canvas: canvas,
      center: Offset(sx, sy),
      radius: bubbleRadius * 0.96 * swapScale,
      color: currentBubble,
      power: activePower,
    );

    final nx = nextPreviewPosition.x;
    final ny = nextPreviewPosition.y;

    final nextDockShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(Offset(nx, ny + 2), bubbleRadius * 1.15, nextDockShadow);

    final nextBasePaint = Paint()
      ..color = skin.surfaceColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(nx, ny), bubbleRadius * 1.15, nextBasePaint);

    final nextBorderPaint = Paint()
      ..color = skin.primaryColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(nx, ny), bubbleRadius * 1.15, nextBorderPaint);

    BalloonRenderer.renderBalloon(
      canvas: canvas,
      center: Offset(nx, ny),
      radius: bubbleRadius * 0.75 * (1.0 - _swapAnim * 0.14),
      color: nextBubble,
    );

    final swapLabelPainter = TextPainter(
      text: TextSpan(
        text: 'SWAP',
        style: TextStyle(
          color: skin.subtextColor.withValues(alpha: 0.75),
          fontSize: bubbleRadius * 0.36,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    swapLabelPainter.paint(
      canvas,
      Offset(nx - swapLabelPainter.width / 2, ny + bubbleRadius * 1.28),
    );

    final ax = afterPreviewPosition.x;
    final ay = afterPreviewPosition.y;
    canvas.drawCircle(
      Offset(ax, ay),
      bubbleRadius * 0.88,
      Paint()..color = skin.surfaceColor.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      Offset(ax, ay),
      bubbleRadius * 0.88,
      Paint()
        ..color = skin.accentColor.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    BalloonRenderer.renderBalloon(
      canvas: canvas,
      center: Offset(ax, ay),
      radius: bubbleRadius * 0.56,
      color: afterBubble,
    );
    final thenLabelPainter = TextPainter(
      text: TextSpan(
        text: 'THEN',
        style: TextStyle(
          color: skin.subtextColor.withValues(alpha: 0.6),
          fontSize: bubbleRadius * 0.32,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    thenLabelPainter.paint(
      canvas,
      Offset(ax - thenLabelPainter.width / 2, ay + bubbleRadius * 1.05),
    );

    final px = powerButtonPosition.x;
    final py = powerButtonPosition.y;
    final hasPower = readyPower != PowerShotType.none;
    final isPowerActive = activePower != PowerShotType.none;
    canvas.drawCircle(
      Offset(px, py),
      bubbleRadius * 0.95,
      Paint()..color = skin.surfaceColor,
    );
    if (hasPower) {
      final pColor = readyPower == PowerShotType.bomb
          ? const Color(0xFFF97316)
          : const Color(0xFF38BDF8);
      canvas.drawCircle(
        Offset(px, py),
        bubbleRadius * 0.95,
        Paint()
          ..color = isPowerActive ? Colors.white : pColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = isPowerActive ? 2.4 : 1.8,
      );
      BalloonRenderer.renderBalloon(
        canvas: canvas,
        center: Offset(px, py),
        radius: bubbleRadius * 0.66,
        color: currentBubble,
        power: readyPower,
      );
    } else {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(px, py), radius: bubbleRadius * 0.95),
        -math.pi / 2,
        2 * math.pi * (powerCharge / 3.0),
        false,
        Paint()
          ..color = skin.primaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
      final chargePainter = TextPainter(
        text: TextSpan(
          text: '$powerCharge/3',
          style: TextStyle(
            color: skin.subtextColor,
            fontSize: bubbleRadius * 0.45,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      chargePainter.paint(
        canvas,
        Offset(px - chargePainter.width / 2, py - chargePainter.height / 2),
      );
    }
    final powerLabelPainter = TextPainter(
      text: TextSpan(
        text: hasPower ? (isPowerActive ? 'ACTIVE' : 'POWER') : 'CHARGE',
        style: TextStyle(
          color: hasPower ? skin.primaryColor : skin.subtextColor.withValues(alpha: 0.6),
          fontSize: bubbleRadius * 0.32,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    powerLabelPainter.paint(
      canvas,
      Offset(px - powerLabelPainter.width / 2, py + bubbleRadius * 1.12),
    );

    final rx = shotsIndicatorPosition.x;
    final ry = shotsIndicatorPosition.y;
    final lowShots = !isZenMode && shotsRemaining <= 5;
    final criticalShots = !isZenMode && shotsRemaining <= 2;
    final shotPulse = lowShots ? 0.65 + 0.35 * math.sin(_pulseTime * 8.0) : 1.0;
    final shotAccent = criticalShots
        ? const Color(0xFFEF4444)
        : (lowShots ? const Color(0xFFF59E0B) : skin.primaryColor);

    final shotsDockShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(Offset(rx, ry + 2), bubbleRadius * 1.15, shotsDockShadow);

    final shotsBasePaint = Paint()
      ..color = skin.surfaceColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(rx, ry), bubbleRadius * 1.15, shotsBasePaint);

    final shotsBorderPaint = Paint()
      ..color = shotAccent.withValues(alpha: (lowShots ? 0.95 : 0.6) * shotPulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = lowShots ? 2.2 : 1.5;
    canvas.drawCircle(Offset(rx, ry), bubbleRadius * 1.15, shotsBorderPaint);

    final textSpan = TextSpan(
      text: isZenMode ? '∞' : '$shotsRemaining',
      style: TextStyle(
        color: lowShots ? shotAccent : skin.headingColor,
        fontSize: isZenMode ? bubbleRadius * 1.1 : bubbleRadius * 0.85,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.2,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(rx - textPainter.width / 2, ry - textPainter.height / 2),
    );

    final foulDotsCount = maxFoulsBeforeDrop;
    final dotRadius = bubbleRadius * 0.12;
    final dotSpacing = bubbleRadius * 0.35;
    final startDotX = shooterPosition.x - ((foulDotsCount - 1) * dotSpacing) / 2;
    final dotY = shooterPosition.y + bubbleRadius * 1.95;

    for (int i = 0; i < foulDotsCount; i++) {
      final dx = startDotX + i * dotSpacing;
      final isFilled = i < (maxFoulsBeforeDrop - foulCount);
      final foulDotPaint = Paint()
        ..color = isFilled
            ? skin.accentColor.withValues(alpha: 0.9)
            : Colors.redAccent.withValues(alpha: 0.4)
        ..style = isFilled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawCircle(Offset(dx, dotY), dotRadius, foulDotPaint);
    }
  }
}
