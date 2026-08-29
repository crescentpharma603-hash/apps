import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../provider/marketing_provider.dart';
import 'pos_screen.dart';

class DraftsScreen extends StatelessWidget {
  const DraftsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bill Drafts')),
      body: Consumer<MarketingProvider>(
        builder: (context, provider, child) {
          if (provider.drafts.isEmpty) {
            return const Center(child: Text('No saved drafts.'));
          }

          return ListView.builder(
            itemCount: provider.drafts.length,
            itemBuilder: (context, index) {
              final draft = provider.drafts[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text('Client: ${draft.clientId}'),
                  subtitle: Text(
                    'Items: ${draft.items.length} | Total: \$${draft.totalAmount.toStringAsFixed(2)}\nDate: ${draft.date.toString().substring(0, 16)}',
                  ),
                  isThreeLine: true,
                  trailing: ElevatedButton(
                    onPressed: () {
                      provider.resumeDraft(draft);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const PosScreen()),
                      );
                    },
                    child: const Text('Resume'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
