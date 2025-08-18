import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:stackfood_multivendor/features/cart/controllers/cart_controller.dart';
import 'package:stackfood_multivendor/util/styles.dart';
import 'package:stackfood_multivendor/helper/route_helper.dart';  // <-- new import

class CartWidget extends StatelessWidget {
  final Color? color;
  final double size;
  final bool fromRestaurant;
  const CartWidget({
    super.key,
    required this.color,
    required this.size,
    this.fromRestaurant = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      // when tapped, run the previously commented-out Get.toNamed(...) call
      onTap: () => Get.toNamed(RouteHelper.getMapViewRoute()),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            Icons.location_on_sharp,
            size: size,
            color: color,
          ),
          GetBuilder<CartController>(builder: (cartController) {
            if (cartController.cartList.isEmpty) {
              return const SizedBox();
            }
            return Positioned(
              top: -5,
              right: -5,
              child: Container(
                height: size < 20 ? 10 : size / 2,
                width: size < 20 ? 10 : size / 2,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fromRestaurant
                      ? Theme.of(context).cardColor
                      : Theme.of(context).primaryColor,
                  border: Border.all(
                    width: size < 20 ? 0.7 : 1,
                    color: fromRestaurant
                        ? Theme.of(context).primaryColor
                        : Theme.of(context).cardColor,
                  ),
                ),
                child: Text(
                  cartController.cartList.length.toString(),
                  style: robotoRegular.copyWith(
                    fontSize: size < 20 ? size / 3 : size / 3.8,
                    color: fromRestaurant
                        ? Theme.of(context).primaryColor
                        : Theme.of(context).cardColor,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
