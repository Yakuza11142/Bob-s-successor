import 'dart:js_interop';
import 'package:web/web.dart' as web;

@JS('eval')
external JSAny? _jsEval(JSString code);

Future<void> playSynthesizedTone({
  required double frequencyHz,
  required int durationMs,
  required double gain,
}) async {
  try {
    final sec = (durationMs / 1000.0).clamp(0.03, 1.0);
    final safeFreq = frequencyHz.clamp(110.0, 2200.0);
    final safeGain = gain.clamp(0.01, 0.35);
    final script = '''
      (() => {
        const AudioCtx = window.AudioContext || window.webkitAudioContext;
        if (!AudioCtx) return;
        const ctx = window.__heistAudioCtx || (window.__heistAudioCtx = new AudioCtx());
        if (ctx.state === 'suspended') { ctx.resume(); }
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime($safeFreq, ctx.currentTime);
        g.gain.setValueAtTime($safeGain, ctx.currentTime);
        g.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + $sec);
        osc.connect(g);
        g.connect(ctx.destination);
        osc.start();
        osc.stop(ctx.currentTime + $sec);
      })();
    ''';
    _jsEval(script.toJS);
    web.window;
  } catch (_) {}
}
