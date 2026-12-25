import 'package:flutter/material.dart';

class CustomerCard extends StatelessWidget {
  const CustomerCard({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Card(child: ListTile(title: Text(name)));
}
