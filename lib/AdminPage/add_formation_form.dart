import 'package:flutter/material.dart';
import 'package:ufr_sama2026/service/firestore_service.dart';

class AddFormationForm extends StatefulWidget {
  const AddFormationForm({super.key});

  @override
  _AddFormationFormState createState() => _AddFormationFormState();
}

class _AddFormationFormState extends State<AddFormationForm> {
  final FirestoreService _firestoreService = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String? _selectedUFR;
  String? _selectedLevel;
  String? _selectedDepartment;

  List<String> _ufrList = [];
  List<String> _departmentList = [];
  final List<String> _levelList = ['L1', 'L2', 'L3', 'M1', 'M2', 'Doctorat'];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      _ufrList = await _firestoreService.getUFRs();
      _departmentList = await _firestoreService.getDepartments();
    } catch (e) {
      print('Erreur chargement données: $e');
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedUFR == null ||
          _selectedLevel == null ||
          _selectedDepartment == null) {
        _showStyledDialog(
          'Veuillez remplir tous les champs obligatoires',
          isError: true,
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      final success = await _firestoreService.addFormation(
        name: _nameController.text.trim(),
        code: _codeController.text.trim(),
        ufr: _selectedUFR!,
        level: _selectedLevel!,
        description: _descriptionController.text.trim(),
        department: _selectedDepartment!,
      );

      setState(() {
        _isLoading = false;
      });

      if (success != null) {
        _showStyledDialog(
          'Formation ajoutée avec succès',
          isError: false,
          closeOnOk: true,
        );
      } else {
        _showStyledDialog(
          'Erreur lors de l\'ajout de la formation',
          isError: true,
        );
      }
    }
  }

  void _showStyledDialog(
    String message, {
    bool isError = true,
    bool closeOnOk = false,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: isError ? Colors.red : Colors.green,
            ),
            SizedBox(width: 8),
            Text(
              isError ? 'Erreur' : 'Succès',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(message, style: TextStyle(fontSize: 16)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Color(0xFF2E3192)),
            onPressed: () {
              Navigator.of(context).pop();
              if (closeOnOk && !isError) Navigator.pop(context, true);
            },
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.school, color: Color(0xFF2E3192)),
          SizedBox(width: 8),
          Text(
            'Ajouter une nouvelle formation',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
      content: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nom de la formation
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Nom de la formation*',
                        labelStyle: TextStyle(fontSize: 14),
                        prefixIcon: Icon(Icons.school),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer le nom de la formation';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Code de la formation
                    TextFormField(
                      controller: _codeController,
                      decoration: InputDecoration(
                        labelText: 'Code formation*',
                        labelStyle: TextStyle(fontSize: 14),
                        prefixIcon: Icon(Icons.code),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer le code de la formation';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Sélection UFR
                    DropdownButtonFormField<String>(
                      initialValue: _selectedUFR,
                      decoration: InputDecoration(
                        labelText: 'UFR*',
                        labelStyle: TextStyle(fontSize: 14),
                        prefixIcon: Icon(Icons.account_balance),
                        border: OutlineInputBorder(),
                      ),
                      items: _ufrList.map((ufr) {
                        return DropdownMenuItem(value: ufr, child: Text(ufr));
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedUFR = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Veuillez sélectionner une UFR';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Sélection Département
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDepartment,
                      decoration: InputDecoration(
                        labelText: 'Département*',
                        labelStyle: TextStyle(fontSize: 14),
                        prefixIcon: Icon(Icons.business),
                        border: OutlineInputBorder(),
                      ),
                      items: _departmentList.map((dept) {
                        return DropdownMenuItem(value: dept, child: Text(dept));
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedDepartment = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Veuillez sélectionner un département';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Sélection Niveau
                    DropdownButtonFormField<String>(
                      initialValue: _selectedLevel,
                      decoration: InputDecoration(
                        labelText: 'Niveau*',
                        labelStyle: TextStyle(fontSize: 14),
                        prefixIcon: Icon(Icons.timeline),
                        border: OutlineInputBorder(),
                      ),
                      items: _levelList.map((level) {
                        return DropdownMenuItem(
                          value: level,
                          child: Text(level),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedLevel = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Veuillez sélectionner un niveau';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description (optionnel)',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: Color(0xFF2E3192)),
          child: Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submitForm,
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFF2E3192),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isLoading
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
              : Text('Ajouter la formation'),
        ),
      ],
    );
  }
}
