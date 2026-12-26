import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _channel = EventChannel('e_medrese/compass');

/// Telefonun baktığı yön: gerçek kuzeyden saat yönünde derece (0–360).
/// Pusula sensörü yoksa hata verir. Şehir yalnız manyetik sapma içindir.
///
/// Tek yayındır: kanal da tektir, iki abonelik birbirinin sensörünü kapatırdı.
final compassProvider = StreamProvider.autoDispose<double>((ref) {
  final city = ref.watch(cityProvider);
  return _channel
      .receiveBroadcastStream({'lat': city?.latitude, 'lon': city?.longitude})
      .map((e) => (e as num).toDouble());
});

/// [from] açısından [to] yönüne kısa yoldan dönülünce varılan açı.
/// 360'ta sıfırlanmaz; ok 359°'den 1°'ye geri dönmeden geçer.
double turnTo(double from, double to) => from + ((to - from + 180) % 360 - 180);
