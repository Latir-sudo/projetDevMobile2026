import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette de couleurs cohérentes pour l'application SAMA UFR
class AppColors {
  // === DÉGRADÉS PRINCIPAUX ===

  // Bleu → Vert (Articles, Livres, Documents)
  static const List<Color> gradientBlueGreen = [
    Color(0xFF2E3192), // Bleu principal
    Color(0xFF2ECC71), // Vert menthe
  ];

  // Violet → Bleu (Événements, Actualités)
  static const List<Color> gradientPurpleBlue = [
    Color(0xFF9B59B6), // Violet
    Color(0xFF2E3192), // Bleu principal
  ];

  // Orange → Amber (Documents, Examens)
  static const List<Color> gradientOrangeAmber = [
    Color(0xFFF39C12), // Orange
    Color(0xFFE67E22), // Amber foncé
  ];

  // Rose → Violet (Notifications, Favoris)
  static const List<Color> gradientPinkPurple = [
    Color(0xFFE74C3C), // Rose rouge
    Color(0xFF9B59B6), // Violet
  ];

  // Vert → Turquoise (Résultats, Statistiques)
  static const List<Color> gradientGreenTurquoise = [
    Color(0xFF2ECC71), // Vert menthe
    Color(0xFF1ABC9C), // Turquoise
  ];

  // Bleu foncé → Cyan (Emploi du temps, Horaires) - Gradient principal de l'app
  static const List<Color> gradientNavyBlue = [
    Color(0xFF2E3192), // Bleu principal
    Color(0xFF1BFFFF), // Cyan
  ];

  // === COULEURS INDIVIDUELLES ===

  static const Color primary = Color(0xFF2E3192); // Bleu principal
  static const Color secondary = Color(0xFF2ECC71); // Vert secondaire
  static const Color accent = Color(0xFF9B59B6); // Violet accent
  static const Color danger = Color(0xFFE74C3C); // Rouge danger
  static const Color warning = Color(0xFFF39C12); // Orange warning
  static const Color success = Color(0xFF2ECC71); // Vert succès
  static const Color info = Color(0xFF2E3192); // Bleu info

  // Couleurs neutres
  static const Color darkText = Color(0xFF2C3E50); // Texte foncé
  static const Color lightText = Color(0xFF7F8C8D); // Texte clair
  static const Color background = Color(0xFFFFFFFF); // Fond blanc
  static const Color border = Color(0xFFEEEEEE); // Bordures légères

  // === MÉTHODES UTILITAIRES ===

  /// Obtenir un dégradé linéaire
  static LinearGradient getGradient(
    List<Color> colors, {
    Alignment begin = Alignment.topLeft,
    Alignment end = Alignment.bottomRight,
  }) {
    return LinearGradient(begin: begin, end: end, colors: colors);
  }

  /// Obtenir un dégradé pour un type de section
  static LinearGradient getGradientForSection(String section) {
    switch (section.toLowerCase()) {
      case 'article':
      case 'livre':
      case 'document':
        return getGradient(gradientBlueGreen);
      case 'event':
      case 'evenement':
      case 'news':
      case 'actualite':
        return getGradient(gradientPurpleBlue);
      case 'exam':
      case 'examen':
      case 'test':
        return getGradient(gradientOrangeAmber);
      case 'favorite':
      case 'favori':
      case 'notification':
        return getGradient(gradientPinkPurple);
      case 'result':
      case 'resultat':
      case 'statistique':
        return getGradient(gradientGreenTurquoise);
      case 'schedule':
      case 'emploi du temps':
      case 'horaire':
        return getGradient(gradientNavyBlue);
      default:
        return getGradient(gradientBlueGreen);
    }
  }

  /// Obtenir une couleur pour un type de section
  static Color getColorForSection(String section) {
    switch (section.toLowerCase()) {
      case 'article':
      case 'livre':
        return primary;
      case 'event':
      case 'evenement':
        return accent;
      case 'exam':
      case 'examen':
        return warning;
      case 'result':
      case 'resultat':
        return success;
      case 'document':
        return warning;
      case 'notification':
      case 'favorite':
        return danger;
      default:
        return primary;
    }
  }

  void _showStyledDialog(
    BuildContext context,
    String message, {
    String title = 'Information',
    bool isError = false,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    String confirmText = 'OK',
    String cancelText = 'Annuler',
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withOpacity(0.5),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation1, animation2) {
        return Container();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.elasticOut),
          child: FadeTransition(
            opacity: animation,
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: Colors.white,
              titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              title: Column(
                children: [
                  // Icône
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isError
                          ? Colors.red.withOpacity(0.1)
                          : AppColors.success.withOpacity(0.1),
                    ),
                    child: Icon(
                      isError
                          ? Icons.error_outline
                          : Icons.check_circle_outline,
                      size: 60,
                      color: isError ? Colors.red : AppColors.success,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkText,
                    ),
                  ),
                ],
              ),
              content: Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.lightText,
                  height: 1.5,
                ),
              ),
              actions: [
                if (onCancel != null)
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onCancel();
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      cancelText,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isError
                          ? [Colors.red, Colors.redAccent]
                          : AppColors.gradientBlueGreen,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: (isError ? Colors.red : AppColors.primary)
                            .withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (onConfirm != null) {
                        onConfirm();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      confirmText,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
