import 'package:flutter/material.dart';

import 'paged_list.dart';

/// The screen the demo runs: a list that loads the next page when the scroll
/// reaches the end, and says what the append cost.
class ListScreen extends StatefulWidget {
  const ListScreen({required this.list, super.key});

  final PagedList<String> list;

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  final _scroll = ScrollController();
  bool _loading = false;
  String _status = 'not loaded';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
    _first();
  }

  @override
  void dispose() {
    _scroll.removeListener(_maybeLoadMore);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _first() async {
    setState(() => _loading = true);
    final outcome = await widget.list.loadFirstPage();
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = false;
      _status = outcome.name;
    });
  }

  void _maybeLoadMore() {
    if (!_scroll.hasClients || _loading || widget.list.atEnd) {
      return;
    }
    if (_scroll.position.pixels < _scroll.position.maxScrollExtent - 200) {
      return;
    }
    _more();
  }

  Future<void> _more() async {
    setState(() => _loading = true);
    final outcome = await widget.list.loadMore();
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = false;
      _status = outcome.name;
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.list.items;
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text('${items.length} rows, last load: $_status'),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              itemCount: items.length + (widget.list.atEnd ? 0 : 1),
              itemBuilder: (context, index) {
                if (index >= items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return ListTile(title: Text(items[index]));
              },
            ),
          ),
        ],
      ),
    );
  }
}
