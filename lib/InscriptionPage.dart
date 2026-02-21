// InscriptionPage.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:ufr_sama2026/login_page.dart';
import 'package:ufr_sama2026/service/auth.dart';

class InscriptionPage extends StatefulWidget {
  const InscriptionPage({super.key});

  @override
  State<InscriptionPage> createState() => _InscriptionPageState();
}

class _InscriptionPageState extends State<InscriptionPage> {
  // Pour styliser les AlertDialog (snackbar déjà stylisée)
  void showStyledDialog(String message, {bool isError = true}) {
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
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  String? typeCompte;
  String? role; // Variable pour stocker le rôle technique

  final TextEditingController prenomController = TextEditingController();
  final TextEditingController nomController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;

  @override
  void dispose() {
    prenomController.dispose();
    nomController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Convertir le type de compte affiché en rôle technique
  String _convertToRole(String? typeCompte) {
    switch (typeCompte) {
      case "Compte Etudiant":
        return "student";
      case "Compte Professeur":
        return "teacher";
      default:
        return "student"; // Valeur par défaut
    }
  }

  // Méthode d'inscription avec stockage dans Firestore
  Future<void> registerUser() async {
    // Validation des champs
    if (emailController.text.isEmpty ||
        passwordController.text.isEmpty ||
        prenomController.text.isEmpty ||
        nomController.text.isEmpty ||
        typeCompte == null) {
      showMessage("Veuillez remplir tous les champs");
      return;
    }

    // Validation de l'email
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(emailController.text.trim())) {
      showMessage("Veuillez entrer un email valide");
      return;
    }

    // Validation du mot de passe
    if (passwordController.text.length < 6) {
      showMessage("Le mot de passe doit contenir au moins 6 caractères");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // Convertir le type de compte en rôle technique
      role = _convertToRole(typeCompte);

      // Inscription avec le service Auth qui gère Firestore
      await Auth().createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        firstName: prenomController.text.trim(),
        lastName: nomController.text.trim(),
        role: role!,
      );

      showMessage(
        "Inscription réussie ! Vous pouvez maintenant vous connecter.",
        isError: false,
      );

      // Redirection vers la page de connexion après un délai
      Future.delayed(const Duration(seconds: 2), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
        );
      });
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'email-already-in-use':
          errorMessage = "Cet email est déjà utilisé par un autre compte.";
          break;
        case 'invalid-email':
          errorMessage = "L'adresse email n'est pas valide.";
          break;
        case 'operation-not-allowed':
          errorMessage =
              "L'inscription par email/mot de passe n'est pas activée.";
          break;
        case 'weak-password':
          errorMessage = "Le mot de passe est trop faible.";
          break;
        default:
          errorMessage = "Erreur lors de l'inscription: ${e.message}";
      }
      showMessage(errorMessage);
    } catch (e) {
      showMessage("Erreur lors de l'inscription: $e");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: Duration(seconds: isError ? 3 : 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    print('Building InscriptionPage');
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: ListView(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Ajout du logo
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18.0),
                    child: Image.asset('assets/images/logo.jpg', height: 90),
                  ),
                  Text(
                    'Créer un compte',
                    style: TextStyle(
                      fontSize: 28,
                      color: Color(0xFF2E3192),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Champ Prénom
                  _buildTextField(
                    controller: prenomController,
                    label: "Prénom",
                    hintText: 'Entrez votre prénom',
                    icon: Icons.person_outline,
                  ),

                  const SizedBox(height: 15),

                  // Champ Nom
                  _buildTextField(
                    controller: nomController,
                    label: "Nom",
                    hintText: 'Entrez votre nom',
                    icon: Icons.person_outline,
                  ),

                  const SizedBox(height: 15),

                  // Champ Email
                  _buildTextField(
                    controller: emailController,
                    label: "Email",
                    hintText: 'Votre email professionnel',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 15),

                  // Champ Mot de passe
                  Container(
                    padding: const EdgeInsets.only(left: 18, right: 8),
                    margin: const EdgeInsets.symmetric(horizontal: 0),
                    decoration: BoxDecoration(
                      border: Border.all(color: Color(0xFFDFE2E8)),
                      borderRadius: BorderRadius.circular(14),
                      color: const Color(0xFFF8F9FB),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TextField(
                      obscureText: hidePassword,
                      controller: passwordController,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Définir un mot de passe',
                        labelText: "Mot de passe",
                        icon: Icon(
                          Icons.lock_outline,
                          color: Color(0xFFB0B3B8),
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            hidePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: Color(0xFFB0B3B8),
                          ),
                          onPressed: () {
                            setState(() {
                              hidePassword = !hidePassword;
                            });
                          },
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Sélection du type de compte
                  Container(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    margin: const EdgeInsets.symmetric(horizontal: 0),
                    child: Row(
                      children: [
                        Text(
                          "Type de compte",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF2E3192),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 0),
                    decoration: BoxDecoration(
                      color: Color(0xFFF8F9FB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Color(0xFFDFE2E8)),
                    ),
                    child: Column(
                      children: [
                        RadioListTile<String>(
                          title: const Text(
                            "Compte Étudiant",
                            style: TextStyle(fontSize: 16),
                          ),
                          value: "Compte Etudiant",
                          groupValue: typeCompte,
                          onChanged: (value) {
                            setState(() {
                              typeCompte = value;
                            });
                          },
                          activeColor: Color(0xFF2E3192),
                        ),
                        RadioListTile<String>(
                          title: const Text(
                            "Compte Professeur",
                            style: TextStyle(fontSize: 16),
                          ),
                          value: "Compte Professeur",
                          groupValue: typeCompte,
                          onChanged: (value) {
                            setState(() {
                              typeCompte = value;
                            });
                          },
                          activeColor: Color(0xFF2E3192),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Bouton d'inscription
                  Container(
                    height: 50,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        colors: [Color(0xFF2E3192), Color(0xFF3498DB)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: isLoading ? null : registerUser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              "S'inscrire",
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.1,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Lien vers la connexion
                  Container(
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Vous avez déjà un compte? ",
                          style: TextStyle(color: Color(0xFF2E3192)),
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => LoginPage(),
                              ),
                            );
                          },
                          child: Text(
                            "Se connecter",
                            style: TextStyle(
                              color: Color(0xFF3498DB),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget réutilisable pour les champs texte
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(fontSize: 16, color: Color(0xFF2E3192)),
        decoration: InputDecoration(
          filled: true,
          fillColor: const Color(0xFFF8F9FB),
          labelText: label,
          labelStyle: TextStyle(
            color: Color(0xFF2E3192),
            fontWeight: FontWeight.w500,
          ),
          hintText: hintText,
          hintStyle: TextStyle(color: Colors.grey[400]),
          prefixIcon: Icon(icon, color: Color(0xFFB0B3B8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Color(0xFFDFE2E8)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Color(0xFF2E3192), width: 2),
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 18, horizontal: 18),
        ),
      ),
    );
  }
}
