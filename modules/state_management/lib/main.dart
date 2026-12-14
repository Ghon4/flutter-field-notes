import 'package:flutter/material.dart';

import 'bloc_view.dart';
import 'getx_view.dart';
import 'rate.dart';
import 'riverpod_view.dart';

void main() => runApp(const RatesApp());

class RatesApp extends StatelessWidget {
  const RatesApp({this.repository, super.key});

  final RatesRepository? repository;

  @override
  Widget build(BuildContext context) {
    final RatesRepository rates = repository ?? FakeRatesRepository();
    return MaterialApp(
      home: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('EGP rates, three ways'),
            bottom: const TabBar(
              tabs: <Widget>[
                Tab(text: 'BLoC'),
                Tab(text: 'Riverpod'),
                Tab(text: 'GetX'),
              ],
            ),
          ),
          body: TabBarView(
            children: <Widget>[
              RatesBlocView(repository: rates),
              RatesRiverpodPage(repository: rates),
              RatesGetxView(repository: rates),
            ],
          ),
        ),
      ),
    );
  }
}
