import 'package:flutter/material.dart';
import 'package:ufr_sama2026/utils/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class DocumentValidationPage extends StatefulWidget {
  final String documentId;
  final String documentTitle;
  final String studentEmail;
  final String documentType;
  final Map<String, dynamic>?
  documentData; // Pour plus d'informations si nécessaire

  const DocumentValidationPage({
    super.key,
    required this.documentId,
    required this.documentTitle,
    required this.studentEmail,
    required this.documentType,
    this.documentData,
  });

  @override
  State<DocumentValidationPage> createState() => _DocumentValidationPageState();
}

class _DocumentValidationPageState extends State<DocumentValidationPage> {
  final TextEditingController _commentController = TextEditingController();
  String _selectedStatus = 'validé';
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          "Validation de document",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: AppColors.gradientNavyBlue,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Carte d'information du document
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Color(0xFF2E3192).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.description,
                                color: Color(0xFF2E3192),
                                size: 30,
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Document à valider",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    widget.documentTitle,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2C3E50),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        _buildInfoRow(
                          icon: Icons.person_outline,
                          label: "Demandeur",
                          value: widget.studentEmail,
                        ),
                        _buildInfoRow(
                          icon: Icons.category_outlined,
                          label: "Type de document",
                          value: _getDocumentTypeLabel(widget.documentType),
                        ),
                        _buildInfoRow(
                          icon: Icons.description_outlined,
                          label: "ID Document",
                          value: widget.documentId,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 20),

                  // Formulaire de validation
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Formulaire de validation",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2C3E50),
                          ),
                        ),
                        SizedBox(height: 20),

                        // Statut
                        Text(
                          "Statut de validation",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                        SizedBox(height: 8),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: DropdownButton<String>(
                            value: _selectedStatus,
                            isExpanded: true,
                            underline: SizedBox(),
                            items: [
                              DropdownMenuItem(
                                value: 'validé',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                      size: 18,
                                    ),
                                    SizedBox(width: 8),
                                    Text('Valider le document'),
                                  ],
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'rejeté',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.cancel,
                                      color: Colors.red,
                                      size: 18,
                                    ),
                                    SizedBox(width: 8),
                                    Text('Rejeter le document'),
                                  ],
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'en_attente',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.access_time,
                                      color: Colors.orange,
                                      size: 18,
                                    ),
                                    SizedBox(width: 8),
                                    Text('Mettre en attente'),
                                  ],
                                ),
                              ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _selectedStatus = value!;
                              });
                            },
                          ),
                        ),

                        SizedBox(height: 20),

                        // Commentaire
                        Text(
                          "Commentaire (optionnel)",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                        SizedBox(height: 8),
                        TextField(
                          controller: _commentController,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText:
                                "Ajoutez un commentaire ou une remarque...",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Color(0xFF2E3192)),
                            ),
                          ),
                        ),

                        SizedBox(height: 20),

                        // Aperçu du document
                        if (widget.documentData != null &&
                            (widget.documentData!['downloadUrl'] != null ||
                                widget.documentData!['attachmentUrl'] != null))
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Aperçu du document",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey[700],
                                ),
                              ),
                              SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final url =
                                      widget.documentData!['downloadUrl'] ??
                                      widget.documentData!['attachmentUrl'];
                                  if (url != null &&
                                      url is String &&
                                      url.isNotEmpty) {
                                    final uri = Uri.parse(url);
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(uri);
                                    } else {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Impossible d\'ouvrir le lien',
                                          ),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: Icon(Icons.visibility),
                                label: Text("Voir le document"),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.blue,
                                  side: BorderSide(color: Colors.blue),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  SizedBox(height: 30),

                  // Boutons d'action
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey[700],
                            side: BorderSide(color: Colors.grey[300]!),
                            padding: EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text("Annuler"),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            _submitValidation();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF2E3192),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text("Confirmer"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
                SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2C3E50),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getDocumentTypeLabel(String type) {
    switch (type) {
      case 'attestation':
        return 'Attestation de scolarité';
      case 'releve':
        return 'Relevé de notes';
      case 'diplome':
        return 'Diplôme';
      case 'certificat':
        return 'Certificat';
      default:
        return type;
    }
  }

  void _submitValidation() {
    setState(() {
      _isLoading = true;
    });

    // Simuler une validation
    Future.delayed(Duration(seconds: 1), () {
      setState(() {
        _isLoading = false;
      });

      String message = '';
      Color color = Colors.green;

      switch (_selectedStatus) {
        case 'validé':
          message = 'Document validé avec succès';
          color = Colors.green;
          break;
        case 'rejeté':
          message = 'Document rejeté';
          color = Colors.red;
          break;
        case 'en_attente':
          message = 'Document mis en attente';
          color = Colors.orange;
          break;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Retourner à la page précédente avec un résultat
      Navigator.pop(context, {
        'status': _selectedStatus,
        'comment': _commentController.text,
      });
    });
  }
}
