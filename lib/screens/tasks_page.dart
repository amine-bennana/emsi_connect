import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ── TP6-2 Partie IV : Gestion des tâches avec PostgreSQL & Supabase Realtime ──

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final _supabase = Supabase.instance.client;

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showTaskDialog({Map<String, dynamic>? task}) async {
    final isEditing = task != null;
    final titleController = TextEditingController(
      text: isEditing ? (task['title'] as String? ?? '') : '',
    );
    final descriptionController = TextEditingController(
      text: isEditing ? (task['description'] as String? ?? '') : '',
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEditing ? 'Modifier la tâche' : 'Nouvelle tâche'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Titre',
                    hintText: 'Ex: Réviser le TP Flutter',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Le titre est obligatoire';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Détails de la tâche (optionnel)',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(isEditing ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        );
      },
    );

    if (saved != true) {
      titleController.dispose();
      descriptionController.dispose();
      return;
    }

    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    titleController.dispose();
    descriptionController.dispose();

    final user = _supabase.auth.currentUser;
    if (user == null) {
      _showMessage('Utilisateur non authentifié.', isError: true);
      return;
    }

    try {
      if (isEditing) {
        await _supabase
            .from('tasks')
            .update({
              'title': title,
              'description': description,
            })
            .eq('id', task['id']);
        _showMessage('Tâche mise à jour.');
      } else {
        await _supabase.from('tasks').insert({
          'title': title,
          'description': description,
          'completed': false,
          'user_id': user.id,
        });
        _showMessage('Tâche ajoutée.');
      }
    } catch (e) {
      _showMessage('Erreur lors de l\'enregistrement : $e', isError: true);
    }
  }

  Future<void> _toggleCompleted(Map<String, dynamic> task) async {
    final current = task['completed'] as bool? ?? false;
    try {
      await _supabase
          .from('tasks')
          .update({'completed': !current})
          .eq('id', task['id']);
    } catch (e) {
      _showMessage('Impossible de modifier l\'état : $e', isError: true);
    }
  }

  Future<void> _deleteTask(Map<String, dynamic> task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Supprimer la tâche'),
          content: Text(
            'Voulez-vous vraiment supprimer « ${task['title'] ?? ''} » ?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _supabase.from('tasks').delete().eq('id', task['id']);
      _showMessage('Tâche supprimée.');
    } catch (e) {
      _showMessage('Erreur lors de la suppression : $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mes tâches')),
        body: const Center(
          child: Text('Veuillez vous connecter pour voir vos tâches.'),
        ),
      );
    }

    final tasksStream = _supabase
        .from('tasks')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mes tâches',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.green,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: tasksStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Erreur de chargement : ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final tasks = snapshot.data ?? [];
          if (tasks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.task_alt, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Aucune tâche pour le moment.',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Appuyez sur + pour en ajouter une.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              final title = task['title'] as String? ?? '';
              final description = task['description'] as String? ?? '';
              final completed = task['completed'] as bool? ?? false;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Checkbox(
                    value: completed,
                    onChanged: (_) => _toggleCompleted(task),
                  ),
                  title: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration:
                          completed ? TextDecoration.lineThrough : null,
                      color: completed ? Colors.grey : null,
                    ),
                  ),
                  subtitle: description.isNotEmpty ? Text(description) : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Modifier',
                        onPressed: () => _showTaskDialog(task: task),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        tooltip: 'Supprimer',
                        onPressed: () => _deleteTask(task),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTaskDialog(),
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
