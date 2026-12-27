import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'calculator.dart';
import 'engine.dart';
import 'keypad.dart';

void main() => runApp(const FoldApp());

class FoldApp extends StatelessWidget {
  const FoldApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fold',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff5142be)),
      scaffoldBackgroundColor: const Color(0xffeff0fa),
      splashFactory: InkRipple.splashFactory,
    ),
    home: const _Workspace(),
  );
}

class _Clear extends Intent {
  const _Clear();
}

class _Compute extends Intent {
  const _Compute();
}

class _Workspace extends StatefulWidget {
  const _Workspace();

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  final calc = Calculator();

  @override
  void dispose() {
    calc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Shortcuts(
      shortcuts: const {SingleActivator(LogicalKeyboardKey.escape): _Clear()},
      child: Actions(
        actions: {
          _Clear: CallbackAction<_Clear>(
            onInvoke: (_) {
              calc.clear();
              calc.focus.requestFocus();
              return null;
            },
          ),
          _Compute: CallbackAction<_Compute>(
            onInvoke: (_) {
              calc.calculate();
              return null;
            },
          ),
        },
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1152),
            child: ListenableBuilder(
              listenable: calc,
              builder: (_, _) => LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth >= 840;
                  final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                  final margin = box.maxWidth < 500 ? 10.0 : 18.0;
                  return Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.all(margin),
                          child: LayoutBuilder(
                            builder: (context, inner) => SingleChildScrollView(
                              child: SizedBox(
                                height: math.max(
                                  inner.maxHeight,
                                  300 * scale + 110,
                                ),
                                child: Column(
                                  children: [
                                    _Display(calc, wide: wide),
                                    const SizedBox(height: 8),
                                    Expanded(child: Keypad(calc)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (wide)
                        SizedBox(
                          width: box.maxWidth * .34,
                          child: _History(calc),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Display extends StatelessWidget {
  const _Display(this.calc, {required this.wide});
  final Calculator calc;
  final bool wide;

  Future<void> showHistory(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: .72,
        child: ListenableBuilder(
          listenable: calc,
          builder: (_, _) => _History(calc, sheet: true),
        ),
      ),
    );
    if (context.mounted) calc.focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xff222347);
    const accent = Color(0xffdef493);
    const light = Color(0xffced0ff);
    return Material(
      color: ink,
      borderRadius: BorderRadius.circular(26),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.layers_rounded, color: accent, size: 25),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Fold',
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (final mode in Angle.values)
                  Semantics(
                    selected: calc.angle == mode,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: calc.angle == mode ? accent : ink,
                        foregroundColor: calc.angle == mode ? ink : light,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(50, 34),
                      ),
                      onPressed: () {
                        calc.setAngle(mode);
                        calc.focus.requestFocus();
                      },
                      child: Text(
                        mode.name.toUpperCase(),
                        semanticsLabel: mode == Angle.deg
                            ? 'Degrees'
                            : 'Radians',
                      ),
                    ),
                  ),
                if (!wide)
                  IconButton(
                    tooltip: 'History',
                    color: Colors.white,
                    icon: const Icon(Icons.history_rounded),
                    onPressed: () => showHistory(context),
                  ),
              ],
            ),
            Shortcuts(
              shortcuts: const {
                SingleActivator(LogicalKeyboardKey.enter): _Compute(),
                SingleActivator(LogicalKeyboardKey.numpadEnter): _Compute(),
                CharacterActivator('='): _Compute(),
              },
              child: TextField(
                controller: calc.editor,
                focusNode: calc.focus,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                textAlign: TextAlign.right,
                style: const TextStyle(color: Colors.white, fontSize: 22),
                cursorColor: accent,
                inputFormatters: [
                  TextInputFormatter.withFunction(calc.formatEdit),
                ],
                onChanged: calc.edited,
                onEditingComplete: calc.calculate,
                onTapOutside: (_) {},
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                  hintText: 'Enter an expression',
                  hintStyle: TextStyle(color: light, fontSize: 17),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xff62648a)),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: light, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(46) * 1.25,
              child: Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  liveRegion: true,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: calc.error == null,
                    child: Text(
                      calc.error ?? calc.result,
                      key: const Key('answer'),
                      style: TextStyle(
                        color: calc.error != null
                            ? const Color(0xffffbeb4)
                            : (calc.committed ? accent : Colors.white),
                        fontSize: calc.error != null ? 18 : 46,
                        height: 1.2,
                        fontWeight: FontWeight.bold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History(this.calc, {this.sheet = false});
  final Calculator calc;
  final bool sheet;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xfffaf9ff),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.history_rounded),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'History',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Clear history',
                onPressed: calc.history.isEmpty ? null : calc.clearHistory,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
              if (sheet) const CloseButton(),
            ],
          ),
          const Divider(),
          Expanded(
            child: calc.history.isEmpty
                ? const Center(
                    child: Text(
                      'Press = to save a calculation here.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    itemCount: calc.history.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final item = calc.history[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          calc.recall(item);
                          if (sheet) Navigator.pop(context);
                          calc.focus.requestFocus();
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                item.angle.name.toUpperCase(),
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              Text(
                                item.expression,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                display(item.result),
                                style: Theme.of(context).textTheme.titleLarge,
                                textAlign: TextAlign.end,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}
