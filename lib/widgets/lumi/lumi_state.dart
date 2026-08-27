enum LumiState {
  idle,
  happy,
  sad,
  neutral,
  anxious,
  pain,
  hungry,
  thirsty,
  sleepy,
  yes,
  no,
  hello,
  angry,
}

/// Nomes que devem existir como animações no artboard padrão de `lumi.riv`.
String animationForLumiState(LumiState state) => switch (state) {
  LumiState.idle => 'Idle',
  LumiState.happy => 'Happy',
  LumiState.sad => 'Sad',
  LumiState.neutral => 'Neutral',
  LumiState.anxious => 'Anxious',
  LumiState.pain => 'Pain',
  LumiState.hungry => 'Hungry',
  LumiState.thirsty => 'Thirsty',
  LumiState.sleepy => 'Sleepy',
  LumiState.yes => 'Yes',
  LumiState.no => 'No',
  LumiState.hello => 'Hello',
  LumiState.angry => 'Angry',
};

extension LumiStateDetails on LumiState {
  Duration get reactionDuration => switch (this) {
    LumiState.idle => const Duration(milliseconds: 3200),
    LumiState.happy ||
    LumiState.yes ||
    LumiState.hello => const Duration(milliseconds: 1500),
    LumiState.anxious ||
    LumiState.sad ||
    LumiState.sleepy => const Duration(milliseconds: 2100),
    LumiState.pain => const Duration(milliseconds: 1800),
    LumiState.hungry ||
    LumiState.thirsty ||
    LumiState.angry => const Duration(milliseconds: 1700),
    LumiState.neutral || LumiState.no => const Duration(milliseconds: 1400),
  };

  String get semanticLabel => switch (this) {
    LumiState.idle => 'Lumi está tranquilo',
    LumiState.happy => 'Lumi está feliz',
    LumiState.sad => 'Lumi está triste',
    LumiState.neutral => 'Lumi está calmo',
    LumiState.anxious => 'Lumi demonstra ansiedade de forma suave',
    LumiState.pain => 'Lumi demonstra desconforto',
    LumiState.hungry => 'Lumi demonstra fome',
    LumiState.thirsty => 'Lumi demonstra sede',
    LumiState.sleepy => 'Lumi está com sono',
    LumiState.yes => 'Lumi demonstra aprovação',
    LumiState.no => 'Lumi demonstra negação',
    LumiState.hello => 'Lumi está cumprimentando',
    LumiState.angry => 'Lumi demonstra que está bravo',
  };
}
