import 'package:flutter/material.dart';

import 'base_game.dart';
import 'game_kit.dart';
import '../../../main_widgets/app_toast.dart';

/// اختبار معلومات: a correct answer spends the try and shows the result.
class TriviaQuizGame extends BaseGameWidget {
  const TriviaQuizGame({
    super.key,
    required super.game,
    required super.onResult,
  });

  @override
  State<TriviaQuizGame> createState() => _TriviaQuizGameState();
}

class _TriviaQuizGameState extends State<TriviaQuizGame> with GamePlayMixin {
  late Map<String, dynamic> _question;
  int? _selected;
  bool _answered = false;

  List<Map<String, dynamic>> get _questions {
    final q = widget.game.config['questions'];
    if (q is List && q.isNotEmpty) {
      return q
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [
      {
        'question': 'ما هو رقم السؤال؟',
        'options': ['1', '2', '3', '4'],
        'answerIndex': 0,
      },
    ];
  }

  @override
  void initState() {
    super.initState();
    _question = _questions.first;
  }

  void _choose(int index) async {
    if (_answered || isPlaying) return;
    final answer = _question['answerIndex'] is int
        ? _question['answerIndex'] as int
        : 0;
    setState(() {
      _selected = index;
      _answered = true;
    });
    if (index == answer) {
      await play();
    } else {
      if (mounted) {
        AppToast.snack(
          context,
          SnackBar(
            content: Text(isArabic(context) ? 'إجابة خاطئة' : 'Wrong answer'),
          ),
        );
        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted) setState(() => _answered = false);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final store = GameHost.of(context).storeName;
    final options = _question['options'] is List
        ? List.from(_question['options'])
        : <dynamic>[];
    final answer = _question['answerIndex'] is int
        ? _question['answerIndex'] as int
        : -1;
    return GameFrame(
      game: widget.game,
      headline: isAr ? 'جاوب صح واكسب' : 'Answer right and win',
      subtitle: _question['question']?.toString() ?? '',
      pills: [
        costLabel(context, widget.game),
        attemptsLabel(context, widget.game),
      ],
      footnote: isAr
          ? 'المكافأة تضاف لرصيدك في $store'
          : 'The reward goes to your balance at $store',
      action: isPlaying
          ? const GamePrimaryButton(label: '', loading: true)
          : const SizedBox.shrink(),
      children: List.generate(options.length, (i) {
        final correct = _answered && i == answer;
        final wrong = _answered && _selected == i && i != answer;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: widget.game.canPlay ? () => _choose(i) : null,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: correct
                    ? GameColors.cream
                    : wrong
                    ? const Color(0xFFFFECE3)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: correct || wrong ? GameColors.orange : GameColors.line,
                ),
              ),
              child: Text(
                options[i]?.toString() ?? '',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: GameColors.ink,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
