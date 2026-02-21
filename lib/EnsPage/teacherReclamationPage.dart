import 'package:flutter/material.dart';
import 'package:ufr_sama2026/utils/app_colors.dart';
import 'package:ufr_sama2026/service/teacher_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class TeacherReclamationsPage extends StatefulWidget {
  final TeacherService teacherService;

  const TeacherReclamationsPage({super.key, required this.teacherService});

  @override
  State<TeacherReclamationsPage> createState() =>
      _TeacherReclamationsPageState();
}

class _TeacherReclamationsPageState extends State<TeacherReclamationsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');
  Map<String, dynamic> _stats = {};
  bool _isLoadingStats = true;
  List<Map<String, dynamic>> _reclamations = [];
  List<Map<String, dynamic>> _filteredReclamations = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadStats();
    _setupReclamationsStream();

    // Ajouter un listener pour le changement d'onglet
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        _filterReclamationsByStatus();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _setupReclamationsStream() {
    widget.teacherService.getTeacherReclamationsStream().listen((reclamations) {
      if (mounted) {
        setState(() {
          _reclamations = reclamations;
          _filterReclamationsByStatus();
        });
        _loadStats(); // Recharger les stats
      }
    });
  }

  void _filterReclamationsByStatus() {
    String statusFilter;
    switch (_tabController.index) {
      case 0: // Toutes
        statusFilter = 'all';
        break;
      case 1: // En attente
        statusFilter = 'pending';
        break;
      case 2: // En cours
        statusFilter = 'in_progress';
        break;
      case 3: // Traitées (résolues + rejetées)
        statusFilter = 'resolved_rejected';
        break;
      default:
        statusFilter = 'all';
    }

    setState(() {
      if (statusFilter == 'all') {
        _filteredReclamations = _reclamations;
      } else if (statusFilter == 'resolved_rejected') {
        _filteredReclamations = _reclamations
            .where(
              (r) => r['status'] == 'resolved' || r['status'] == 'rejected',
            )
            .toList();
      } else {
        _filteredReclamations = _reclamations
            .where((r) => r['status'] == statusFilter)
            .toList();
      }

      // Appliquer la recherche si elle existe
      if (_searchQuery.isNotEmpty) {
        _filteredReclamations = _filteredReclamations.where((r) {
          final studentName = (r['studentName'] ?? '').toLowerCase();
          final courseName = (r['courseName'] ?? '').toLowerCase();
          final title = (r['title'] ?? '').toLowerCase();
          final query = _searchQuery.toLowerCase();
          return studentName.contains(query) ||
              courseName.contains(query) ||
              title.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _loadStats() async {
    setState(() => _isLoadingStats = true);
    final stats = await widget.teacherService.getReclamationsStats();
    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoadingStats = false;
      });
    }
  }

  Future<void> _viewAttachment(String? filePath) async {
    if (filePath == null || filePath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Aucune pièce jointe'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    try {
      // Si c'est une URL (déjà uploadée)
      if (filePath.startsWith('http')) {
        final Uri url = Uri.parse(filePath);
        if (await canLaunchUrl(url)) {
          await launchUrl(url);
        } else {
          throw 'Impossible d\'ouvrir le lien';
        }
      }
      // Si c'est un chemin local (pour le développement)
      else {
        final file = File(filePath);
        if (await file.exists()) {
          // Ici vous pouvez implémenter l'ouverture du fichier local
          // Pour l'instant, on affiche juste un message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Fichier local: $filePath'),
              backgroundColor: AppColors.info,
            ),
          );
        } else {
          throw 'Fichier non trouvé';
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _showResponseDialog(Map<String, dynamic> reclamation) async {
    final responseController = TextEditingController(
      text: reclamation['professorResponse'] ?? '',
    );
    final gradeController = TextEditingController(
      text: reclamation['finalGrade']?.toString() ?? '',
    );
    String selectedStatus = reclamation['status'] ?? 'pending';
    double? finalGrade;

    return showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Icon(Icons.message, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Traiter la réclamation',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkText,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Informations sur l'étudiant
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.info.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.info.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Étudiant: ${reclamation['studentName']}',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.info,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Cours: ${reclamation['courseName']}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.darkText,
                              ),
                            ),
                            Text(
                              'Note initiale: ${reclamation['initialGrade']}/20',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.danger,
                              ),
                            ),
                            Text(
                              'Note demandée: ${reclamation['requestedGrade']}/20',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Bouton pour voir la pièce jointe
                      if (reclamation['attachments'] != null &&
                          (reclamation['attachments'] as List).isNotEmpty)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 16),
                          child: ElevatedButton.icon(
                            onPressed: () => _viewAttachment(
                              (reclamation['attachments'] as List).first,
                            ),
                            icon: Icon(Icons.attach_file),
                            label: Text(
                              'Voir la lettre de réclamation',
                              style: GoogleFonts.poppins(),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.info,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),

                      // Statut
                      DropdownButtonFormField<String>(
                        decoration: InputDecoration(
                          labelText: 'Statut',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        initialValue: selectedStatus,
                        items: [
                          DropdownMenuItem(
                            value: 'pending',
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.warning,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('En attente'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'in_progress',
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.info,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('En cours de traitement'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'resolved',
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('Résolue'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'rejected',
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.danger,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('Rejetée'),
                              ],
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            selectedStatus = value!;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      // Note finale (si résolue)
                      if (selectedStatus == 'resolved')
                        TextField(
                          controller: gradeController,
                          decoration: InputDecoration(
                            labelText: 'Nouvelle note (sur 20)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            suffixText: '/20',
                          ),
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (value) {
                            try {
                              finalGrade = double.tryParse(value);
                            } catch (e) {
                              finalGrade = null;
                            }
                          },
                        ),

                      const SizedBox(height: 12),

                      // Réponse du professeur
                      TextField(
                        controller: responseController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Votre réponse',
                          hintText: 'Expliquez votre décision...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Annuler',
                    style: TextStyle(color: AppColors.primary),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    // Validation
                    if (selectedStatus == 'resolved' &&
                        (finalGrade == null ||
                            finalGrade! < 0 ||
                            finalGrade! > 20)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Veuillez entrer une note valide entre 0 et 20',
                          ),
                          backgroundColor: AppColors.warning,
                        ),
                      );
                      return;
                    }

                    try {
                      await widget.teacherService.updateReclamationStatus(
                        reclamationId: reclamation['id'],
                        status: selectedStatus,
                        professorResponse: responseController.text,
                        finalGrade: finalGrade,
                      );

                      if (mounted) {
                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Réclamation mise à jour avec succès',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Erreur: $e'),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppColors.warning;
      case 'in_progress':
        return AppColors.info;
      case 'resolved':
        return AppColors.success;
      case 'rejected':
        return AppColors.danger;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'En attente';
      case 'in_progress':
        return 'En cours';
      case 'resolved':
        return 'Résolue';
      case 'rejected':
        return 'Rejetée';
      default:
        return 'Inconnu';
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.access_time;
      case 'in_progress':
        return Icons.refresh;
      case 'resolved':
        return Icons.check_circle;
      case 'rejected':
        return Icons.cancel;
      default:
        return Icons.help;
    }
  }

  String _getReclamationType(String type) {
    switch (type) {
      case 'exam':
        return 'Examen';
      case 'homework':
        return 'Devoir';
      case 'project':
        return 'Projet';
      case 'oral':
        return 'Oral';
      default:
        return type;
    }
  }

  Widget _buildStatisticsCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF2E3192), const Color(0xFF1BFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatItem(
                'Total',
                '${_stats['total'] ?? 0}',
                Icons.receipt,
                Colors.white,
              ),
              _buildStatItem(
                'En attente',
                '${_stats['pending'] ?? 0}',
                Icons.access_time,
                Colors.white,
              ),
              _buildStatItem(
                'En cours',
                '${_stats['inProgress'] ?? 0}',
                Icons.refresh,
                Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatItem(
                'Résolues',
                '${_stats['resolved'] ?? 0}',
                Icons.check_circle,
                Colors.white,
              ),
              Container(
                height: 30,
                width: 1,
                color: Colors.white.withOpacity(0.3),
              ),
              _buildStatItem(
                'Rejetées',
                '${_stats['rejected'] ?? 0}',
                Icons.cancel,
                Colors.white,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: color.withOpacity(0.9),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
            _filterReclamationsByStatus();
          });
        },
        decoration: InputDecoration(
          hintText: 'Rechercher par étudiant, cours...',
          hintStyle: GoogleFonts.poppins(color: Colors.grey[400]),
          prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        style: GoogleFonts.poppins(),
      ),
    );
  }

  Widget _buildReclamationCard(Map<String, dynamic> reclamation) {
    final statusColor = _getStatusColor(reclamation['status']);
    final hasAttachment =
        reclamation['attachments'] != null &&
        (reclamation['attachments'] as List).isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showResponseDialog(reclamation),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En-tête avec statut et date
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _getStatusIcon(reclamation['status']),
                            size: 14,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _getStatusText(reclamation['status']),
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (reclamation['createdAt'] != null)
                      Text(
                        _dateFormat.format(reclamation['createdAt']),
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.grey[500],
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 12),

                // Informations principales
                Row(
                  children: [
                    // Avatar de l'étudiant
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      child: Text(
                        (reclamation['studentName'] as String)
                            .split(' ')
                            .map((e) => e.isNotEmpty ? e[0] : '')
                            .take(2)
                            .join()
                            .toUpperCase(),
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Détails
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reclamation['studentName'],
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            reclamation['courseName'],
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_getReclamationType(reclamation['type'])} • ${reclamation['title']}',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Description
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Text(
                    reclamation['description'],
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.darkText,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                const SizedBox(height: 12),

                // Notes et pièce jointe
                Row(
                  children: [
                    // Notes
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Init: ${reclamation['initialGrade']}/20',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Dem: ${reclamation['requestedGrade']}/20',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.success,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Spacer(),

                    // Indicateur de pièce jointe
                    if (hasAttachment)
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.info.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.attach_file,
                              size: 14,
                              color: AppColors.info,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Lettre jointe',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: AppColors.info,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),

                // Réponse du professeur si existante
                if (reclamation['professorResponse'] != null &&
                    reclamation['professorResponse'].isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.reply, size: 16, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Votre réponse: ${reclamation['professorResponse']}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.darkText,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.inbox, size: 64, color: AppColors.primary),
          ),
          const SizedBox(height: 24),
          Text(
            'Aucune réclamation',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Les réclamations des étudiants apparaîtront ici',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          'Gestion des Réclamations',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [const Color(0xFF2E3192), const Color(0xFF1BFFFF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withOpacity(0.7),
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          tabs: const [
            Tab(icon: Icon(Icons.list), text: 'Toutes'),
            Tab(icon: Icon(Icons.access_time), text: 'En attente'),
            Tab(icon: Icon(Icons.refresh), text: 'En cours'),
            Tab(icon: Icon(Icons.done_all), text: 'Traitées'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Statistiques
          if (!_isLoadingStats) _buildStatisticsCard(),

          // Barre de recherche
          _buildSearchBar(),

          const SizedBox(height: 8),

          // Liste des réclamations
          Expanded(
            child: _filteredReclamations.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    onRefresh: _loadStats,
                    color: AppColors.primary,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredReclamations.length,
                      itemBuilder: (context, index) {
                        return _buildReclamationCard(
                          _filteredReclamations[index],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Actualiser les données
          _loadStats();
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.refresh, color: Colors.white),
        label: Text(
          'Actualiser',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
      ),
    );
  }
}
