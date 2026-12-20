import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';

/// Ask-the-copilot chat. Live it's Claude with the event, squad and quest as
/// context; offline it falls back to rules over the same data.
class CopilotScreen extends StatefulWidget {
  const CopilotScreen({super.key});

  @override
  State<CopilotScreen> createState() => _CopilotScreenState();
}

class _CopilotScreenState extends State<CopilotScreen> {
  final _ctl = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _ctl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask(String q) async {
    if (q.trim().isEmpty) return;
    _ctl.clear();
    final store = StoreScope.read(context);
    final f = store.askCopilot(q);
    _toEnd();
    await f;
    _toEnd();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: AhMotion.of(context, AhMotion.medium), curve: AhMotion.standard);
        }
      });

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.squad;
    final where = s?.event.activities.length ?? 0;
    final suggestions = [
      if (s != null && where > 1) 'I\'m at the ${s.event.activities[1].area} alone, what should I do?',
      if (s != null) 'What\'s our next quest stop?',
      if (s != null) 'Who in my squad should I talk to first?',
      'I don\'t know anyone here. Where do I start?',
    ];
    return PageScaffold(
      title: 'Copilot',
      child: Column(children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.md),
            children: [
              SpeechBubble(
                child: Text(
                  store.isLive
                      ? 'Ask me anything about tonight. I can see the event, your squad and your quest. Written by Claude.'
                      : 'Ask me anything about tonight. Offline demo: answers come from rules over your event, squad and quest.',
                  style: AhText.body,
                ),
              ),
              const SizedBox(height: AhSpace.sm),
              if (store.copilotChat.isEmpty)
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final q in suggestions)
                    GestureDetector(onTap: () => _ask(q), child: AhPill(q, icon: Icons.bolt_rounded)),
                ]),
              for (final t in store.copilotChat)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Align(
                    alignment: t.fromMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: t.fromMe ? AhColors.lime : AhColors.cyanSoft,
                          borderRadius: AhRadius.mdAll,
                          border: Border.all(color: AhColors.ink, width: AhStroke.thin),
                          boxShadow: AhShadows.small,
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (!t.fromMe)
                            Text(t.offline ? 'Copilot · offline' : 'Copilot · Claude',
                                style: AhText.caption.copyWith(color: AhColors.ink, fontSize: 12)),
                          Text(t.text, style: AhText.body.copyWith(fontSize: 15)),
                        ]),
                      ),
                    ),
                  ),
                ),
              if (store.copilotThinking)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5)),
                    const SizedBox(width: AhSpace.xs),
                    Text('Thinking about your night…', style: AhText.caption),
                  ]),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.sm),
            child: Row(children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('copilot-input'),
                  controller: _ctl,
                  decoration: const InputDecoration(hintText: 'Ask the copilot', isDense: true),
                  onSubmitted: _ask,
                ),
              ),
              const SizedBox(width: AhSpace.xs),
              RoundIconButton(
                  icon: Icons.send_rounded, label: 'Ask', color: AhColors.lime, onTap: () => _ask(_ctl.text)),
            ]),
          ),
        ),
      ]),
    );
  }
}
