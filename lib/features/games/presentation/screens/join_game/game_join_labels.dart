// The game detail action bar's join call-to-action labels and icon. Moved
// out of game_detail_screen.dart unchanged (KAN-999, file-size rule 013).

// KAN-1074 D3: the labels are localised in game_detail_labels.dart
// (gameJoinText / gameJoiningText).

String gameJoinIcon(String policy) =>
    policy == 'request' ? 'send' : 'tick-circle';
