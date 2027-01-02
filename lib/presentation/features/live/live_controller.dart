import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Telefonun saati; testte sabitlenir.
final liveClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Açık oyun sayfasının durumu.
final AutoDisposeNotifierProviderFamily<LiveController, LiveState, String>
liveControllerProvider = NotifierProvider.autoDispose.family(
  LiveController.new,
);

/// Oyunun telefondaki hâli.
@immutable
final class LiveState {
  /// Durum.
  const LiveState({
    this.view,
    this.offline = false,
    this.closed = false,
    this.sending,
    this.skew = Duration.zero,
  });

  /// Son görünüm; bağlantı gitse de kalır.
  final LiveView? view;

  /// Son istek sunucuya ulaşamadı mı.
  final bool offline;

  /// Oyun kapandı ya da kişi oyunda değil.
  final bool closed;

  /// Gönderilen cevap; görünüme işlenene kadar durur.
  final String? sending;

  /// Sunucu saati ile telefon saatinin farkı.
  final Duration skew;

  /// Adımın kalanı, sunucu saatine göre.
  Duration remaining(DateTime phoneNow) {
    final left = view?.endsAt?.difference(phoneNow.add(skew)) ?? Duration.zero;
    return left.isNegative ? Duration.zero : left;
  }
}

/// Görünümü güncel tutar, süre dolunca sunucudan ilerletmesini ister.
class LiveController extends AutoDisposeFamilyNotifier<LiveState, String> {
  static const _tick = Duration(seconds: 2);

  final _random = Random();
  late LiveRepository _repo;
  Timer? _poll;
  Timer? _next;
  Timer? _reconnect;
  StreamSubscription<void>? _events;
  Object? _step;
  bool _gone = false;

  /// Canlı yayın koptu, yenisi henüz konuşmadı.
  bool _deaf = false;

  /// Saat farkı; en hızlı gelen yanıttan alınır.
  Duration? _skew;

  @override
  LiveState build(String arg) {
    _repo = ref.watch(liveRepositoryProvider);
    _listen();
    final lifecycle = AppLifecycleListener(
      onResume: () {
        // Arkadayken telefonun saati değişmiş olabilir.
        _skew = null;
        unawaited(refresh());
      },
    );
    _poll = Timer.periodic(_tick, (t) {
      if (t.tick % 5 == 0 || _busy) unawaited(refresh());
    });
    ref.onDispose(() {
      _gone = true;
      unawaited(_events?.cancel());
      _reconnect?.cancel();
      lifecycle.dispose();
      _poll?.cancel();
      _next?.cancel();
    });
    unawaited(Future.microtask(refresh));
    return const LiveState();
  }

  /// Kitaplık ilk okuma başarısızsa yayını kapatır; yeniden açılır.
  void _listen() => _events = _repo
      .changes(arg)
      .listen(
        (_) {
          _deaf = false;
          unawaited(refresh());
        },
        onError: (_) {},
        onDone: () {
          if (_gone || state.closed) return;
          _deaf = true;
          _reconnect = Timer(_tick, _listen);
        },
      );

  /// Kopukken ve yöneten hoca cevapları izlerken sık yenilenir.
  bool get _busy {
    final v = state.view;
    return state.offline ||
        _deaf ||
        v == null ||
        (v.isHost &&
            !v.plays &&
            (v.phase == LivePhase.question || v.phase == LivePhase.vote));
  }

  /// Görünümü sunucudan alır.
  Future<void> refresh() async {
    if (_gone || state.closed) return;
    final result = await _repo.view(arg);
    if (_gone || state.closed) return;
    switch (result) {
      case Ok(:final value):
        _show(value);
      case Err(error: NotFoundFailure()):
        _poll?.cancel();
        _next?.cancel();
        _reconnect?.cancel();
        state = LiveState(view: state.view, closed: true);
      case Err():
        state = LiveState(
          view: state.view,
          offline: true,
          sending: state.sending,
          skew: state.skew,
        );
    }
  }

  void _show(LiveView v) {
    final old = state.view;
    // Geç dönen eski yanıt yenisini ezmesin.
    if (old != null && v.now.isBefore(old.now)) return;
    // Yavaş yanıt sunucu saatini geri gösterir, sayaç olduğundan uzun kalırdı.
    final skew = v.now.difference(ref.read(liveClockProvider)());
    final best = _skew;
    _skew = best == null || skew > best ? skew : best;
    final step = (v.round, v.phase, v.speaker, v.endsAt);
    final sent = v.myChoice != null || (old != null && step != _step);
    state = LiveState(
      view: v,
      sending: sent ? null : state.sending,
      skew: _skew!,
    );
    if (step == _step) return;
    _step = step;
    _next?.cancel();
    if (v.endsAt == null) return;
    final grace = switch (v.phase) {
      LivePhase.question || LivePhase.vote || LivePhase.guess => 1000,
      _ => 0,
    };
    // Bütün sınıf aynı anda istemesin diye küçük bir rastgele gecikme.
    _ask(
      state.remaining(ref.read(liveClockProvider)()) +
          Duration(milliseconds: grace + _random.nextInt(500)),
    );
  }

  /// Adım değişene kadar yineler; istek kaybolursa oyun takılmasın.
  void _ask(Duration wait) {
    final step = _step;
    _next = Timer(wait, () async {
      await _repo.advance(arg, state.view!);
      await refresh();
      if (!_gone && !state.closed && step == _step) _ask(_tick);
    });
  }

  /// Cevap, oy ya da tahmin yollar; olmazsa hatayı döner ve seçim açılır.
  Future<AppFailure?> answer(String choice) async {
    final v = state.view;
    if (v == null || state.sending != null || v.myChoice != null) return null;
    _sending(choice);
    final result = await _repo.answer(arg, v.round, choice);
    if (_gone) return null;
    if (result case Err(:final error)) {
      _sending(null);
      return error;
    }
    unawaited(refresh());
    return null;
  }

  void _sending(String? choice) => state = LiveState(
    view: state.view,
    offline: state.offline,
    closed: state.closed,
    sending: choice,
    skew: state.skew,
  );

  /// Hocanın ya da konuşanın isteğini yapar ve ekranı yeniler.
  Future<AppFailure?> act(
    Future<Result<void, AppFailure>> Function(LiveRepository repo) action,
  ) async {
    final result = await action(_repo);
    unawaited(refresh());
    return switch (result) {
      Ok() => null,
      Err(:final error) => error,
    };
  }

  /// Süren adımı erken geçer; yetkiyi sunucu denetler.
  Future<AppFailure?> skip() => act((r) => r.advance(arg, state.view!));
}
