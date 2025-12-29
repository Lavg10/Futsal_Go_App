import 'package:flutter/material.dart';

class ViewGroundsPage extends StatelessWidget {
  final List<dynamic> grounds;
  final void Function(int) onEdit;
  const ViewGroundsPage({Key? key, required this.grounds, required this.onEdit})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (grounds.isEmpty) {
      return const Center(child: Text('No grounds added yet.'));
    }
    return ListView.builder(
      itemCount: grounds.length,
      itemBuilder: (context, index) {
        final g = grounds[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListTile(
            leading: g['images'] != null && g['images'].isNotEmpty
                ? Image.network(
                    g['images'][0],
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  )
                : const Icon(Icons.image_not_supported),
            title: Text(g['ground_name'] ?? g['groundName'] ?? 'Ground'),
            subtitle: Text('${g['type']} | Rs. ${g['price']}'),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => onEdit(index),
            ),
          ),
        );
      },
    );
  }
}
