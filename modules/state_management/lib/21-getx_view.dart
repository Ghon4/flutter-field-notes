import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'rate.dart';
import 'rates_screen.dart';
import 'getx_rates.dart';

class RatesGetxView extends StatelessWidget {
  const RatesGetxView({required this.repository, super.key});

  final RatesRepository repository;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RatesController>(
      init: RatesController(repository),
      builder: (RatesController controller) {
        return RatesScreen(
          state: controller.state.value,
          onRefresh: controller.load,
        );
      },
    );
  }
}
