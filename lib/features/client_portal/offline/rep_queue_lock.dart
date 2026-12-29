/// TAG-271: one sender at a time. The app and WorkManager run in one process
/// but in two isolates, so the lock is a named port both can see.
library;

import 'dart:async';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

class RepQueueLock {
  RepQueueLock({this.name = 'rep_queue_sender', this.answerLimit = const Duration(seconds: 5)});

  final String name;

  /// A holder that says nothing this long is gone (its engine was closed).
  final Duration answerLimit;

  ReceivePort? _port;
  bool _stop = false;

  /// Another side needs the network now: stop before the next step.
  bool get stopAsked => _stop;

  Future<bool> take() async {
    if (_port != null) return false;
    _stop = false;
    final port = _port = ReceivePort();
    port.listen((message) {
      if (message is SendPort) message.send(true);
      if (message == 'stop') _stop = true;
    });
    for (var attempt = 0; attempt < 2; attempt++) {
      if (IsolateNameServer.registerPortWithName(port.sendPort, name)) return true;
      if (await _holderAnswers()) break;
      IsolateNameServer.removePortNameMapping(name);
    }
    _port = null;
    port.close();
    return false;
  }

  Future<bool> _holderAnswers() async {
    final holder = IsolateNameServer.lookupPortByName(name);
    if (holder == null) return false;
    final reply = ReceivePort();
    try {
      holder.send(reply.sendPort);
      await reply.first.timeout(answerLimit);
      return true;
    } catch (_) {
      return false;
    } finally {
      reply.close();
    }
  }

  void release() {
    final port = _port;
    if (port == null) return;
    if (IsolateNameServer.lookupPortByName(name) == port.sendPort) {
      IsolateNameServer.removePortNameMapping(name);
    }
    _port = null;
    port.close();
  }

  /// Whoever is sending stops after the step it is in.
  void askStop() => IsolateNameServer.lookupPortByName(name)?.send('stop');
}
