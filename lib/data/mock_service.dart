import '../domain/models.dart';
import '../domain/rules.dart';
import 'local_repository.dart';

class MockService {
  final LocalRepository repo;
  MockService(this.repo);
  Future<void> before(String operation) async {
    final delay = repo.current.lab.delayMs;
    if (delay > 0) await Future<void>.delayed(Duration(milliseconds: delay));
    final fail = await repo.transact((s) {
      if (s.lab.errorOperation == operation) {
        s.lab.errorOperation = null;
        return true;
      }
      return false;
    });
    if (fail) {
      throw ShopException('Simulasi error: $operation. Silakan coba lagi.');
    }
  }

  void release(ShopState s, Order o) {
    if (!o.reserved) return;
    for (final l in o.lines) {
      s.product(l.productId).changeStock(l.variantId, l.quantity);
    }
    o.reserved = false;
  }

  void expire(ShopState s) {
    for (final o in s.orders) {
      if (o.status == Fulfillment.unpaid && !s.lab.now.isBefore(o.expires)) {
        release(s, o);
        o.status = Fulfillment.cancelled;
        o.payment = PaymentState.expired;
      }
    }
  }

  Future<void> tick() => repo.transact(expire);
}
