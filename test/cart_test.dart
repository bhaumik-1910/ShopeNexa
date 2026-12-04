import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopnexa/core/services/local_storage_service.dart';
import 'package:shopnexa/data/models/cart_item_model.dart';
import 'package:shopnexa/features/cart/presentation/providers/cart_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('CartNotifier adds items, updates count, and lists in cartProvider', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final container = ProviderContainer(
      overrides: [
        localStorageServiceProvider.overrideWithValue(storage),
      ],
    );

    // Initial cart is empty
    expect(container.read(cartProvider).value, isEmpty);
    expect(container.read(cartCountProvider).value, 0);

    // Add item 1
    final item = CartItemModel(
      id: 'cart_1',
      productId: 'prod_1',
      productName: 'Wireless Headphones',
      productImage: 'https://example.com/img.jpg',
      price: 1999,
      originalPrice: 2999,
      quantity: 1,
      selectedSize: 'M',
      addedAt: DateTime.now(),
    );

    await container.read(cartNotifierProvider.notifier).addToCart(item);

    // Verify cartProvider now contains 1 item
    final cartList = container.read(cartProvider).value!;
    expect(cartList.length, 1);
    expect(cartList.first.productName, 'Wireless Headphones');
    expect(container.read(cartCountProvider).value, 1);

    // Add same product again -> quantity should become 2
    await container.read(cartNotifierProvider.notifier).addToCart(item);
    final updatedList = container.read(cartProvider).value!;
    expect(updatedList.length, 1);
    expect(updatedList.first.quantity, 2);
    expect(container.read(cartCountProvider).value, 2);

    // Verify persistence in local storage
    expect(storage.getCartItems().length, 1);
    expect(storage.getCartItems().first.quantity, 2);
  });
}
