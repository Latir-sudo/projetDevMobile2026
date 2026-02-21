import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class TeacherService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  // Get teacher's courses
  Future<List<Map<String, dynamic>>> getTeacherCourses() async {
    try {
      final userId = currentUserId;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('courses')
          .where('teacherId', isEqualTo: userId)
          .limit(20)
          .get();

      print(' Cours professeur reçus: ${snapshot.docs.length}');
      return snapshot.docs
          .map(
            (doc) => {
              'id': doc.id,
              'name': doc['name'] ?? 'Sans nom',
              'code': doc['code'] ?? '',
              'level': doc['level'] ?? 'N/A',
              'studentCount': doc['studentCount'] ?? 0,
              'schedule': doc['schedule'] ?? 'A définir',
            },
          )
          .toList();
    } catch (e) {
      print(' Erreur récupération cours: $e');
      return [];
    }
  }

  // Get grades for a specific course
  Future<List<Map<String, dynamic>>> getCourseGrades(String courseId) async {
    try {
      final snapshot = await _firestore
          .collection('results')
          .where('courseId', isEqualTo: courseId)
          .limit(100)
          .get();

      print(' Notes récues pour cours $courseId: ${snapshot.docs.length}');
      return snapshot.docs
          .map(
            (doc) => {
              'id': doc.id,
              'studentName': doc['studentName'] ?? 'Sans nom',
              'grade': doc['grade'] ?? 0,
              'status': doc['status'] ?? 'En cours',
            },
          )
          .toList();
    } catch (e) {
      print(' Erreur récupération notes: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTeachingResources() async {
    try {
      final userId = currentUserId;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('documents')
          .where('uploadedBy', isEqualTo: userId)
          .limit(50)
          .get();

      print('Ressources pédagogiques reçues: ${snapshot.docs.length}');

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;

        return {
          'id': doc.id,
          'title': data.containsKey('title')
              ? data['title'] ?? 'Sans titre'
              : 'Sans titre',
          'type': data.containsKey('type') ? data['type'] ?? 'PDF' : 'PDF',
          'uploadDate': data.containsKey('uploadDate')
              ? data['uploadDate']?.toString() ?? ''
              : '',
          'courseId': data.containsKey('courseId')
              ? data['courseId'] ?? ''
              : '',
        };
      }).toList();
    } catch (e, stack) {
      print('Erreur récupération ressources: $e');
      print(stack);
      return [];
    }
  }

  // Stream of teacher's courses (real-time)
  Stream<List<Map<String, dynamic>>> getTeacherCoursesStream() {
    final userId = currentUserId;
    if (userId == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('courses')
        .where('teacherId', isEqualTo: userId)
        .limit(20)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => {
                  'id': doc.id,
                  'name': doc['name'] ?? 'Sans nom',
                  'code': doc['code'] ?? '',
                  'studentCount': doc['studentCount'] ?? 0,
                  'time': doc['time'],
                  'date': doc['date'],
                },
              )
              .toList(),
        )
        .handleError((e) {
          print(' Erreur flux cours: $e');
          return [];
        });
  }

  // Stream of student requests for teacher
  Stream<List<Map<String, dynamic>>> getStudentRequestsStream() {
    final userId = currentUserId;
    if (userId == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('requests')
        .where('assignedTo', isEqualTo: userId)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => {
                  'id': doc.id,
                  'studentName': doc['studentName'] ?? 'Sans nom',
                  'type': doc['type'] ?? 'Demande',
                  'status': doc['status'] ?? 'Pending',
                  'createdAt': doc['createdAt']?.toString() ?? '',
                },
              )
              .toList(),
        )
        .handleError((e) {
          print(' Erreur flux requêtes étudiants: $e');
          return [];
        });
  }

  // Get students for a specific course
  Stream<List<Map<String, dynamic>>> getCourseStudentsStream(String courseId) {
    // Dans cette structure simple, on récupère les notes/résultats liés au cours
    // car chaque résultat lie un étudiant à un cours
    return _firestore
        .collection('results')
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            try {
              final data = doc.data();
              return {
                'id': doc.id,
                'studentName': data['studentName'] ?? 'Sans nom',
                'studentId': data['studentId'] ?? 'N/A',
                'grade': data['grade'],
                'assignmentGrade': data['assignmentGrade'],
                'examGrade': data['examGrade'],
                'status': data['status'] ?? 'N/A',
              };
            } catch (e) {
              print('Erreur parsing étudiant: $e');
              return {
                'id': doc.id,
                'studentName': 'Erreur',
                'studentId': 'N/A',
                'grade': null,
                'assignmentGrade': null,
                'examGrade': null,
                'status': 'N/A',
              };
            }
          }).toList(),
        );
  }

  // Update student grade
  Future<void> updateStudentGrade(
    String resultId,
    double? grade, {
    String? type,
  }) async {
    try {
      Map<String, dynamic> updates = {
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (type == 'assignment') {
        updates['assignmentGrade'] = grade;
      } else if (type == 'exam') {
        updates['examGrade'] = grade;
      } else {
        updates['grade'] = grade;
      }

      // Optionnel: Calculer la note globale si on a les deux
      // Pour l'instant on garde la logique simple demandée par l'utilisateur

      await _firestore.collection('results').doc(resultId).update(updates);
      print('Note mise à jour ($type): $resultId -> $grade');
    } catch (e) {
      print(' Erreur mise à jour note: $e');
      rethrow;
    }
  }

  // Enroll a student to a course (create a result record)
  Future<void> enrollStudent(
    String courseId,
    String courseName,
    String studentId,
    String studentName,
  ) async {
    try {
      // Check if already enrolled
      final existing = await _firestore
          .collection('results')
          .where('courseId', isEqualTo: courseId)
          .where('studentId', isEqualTo: studentId)
          .get();

      if (existing.docs.isEmpty) {
        await _firestore.collection('results').add({
          'courseId': courseId,
          'courseName': courseName,
          'studentId': studentId,
          'studentName': studentName,
          'grade': null,
          'status': 'En cours',
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Update studentCount in course
        await _firestore.collection('courses').doc(courseId).update({
          'studentCount': FieldValue.increment(1),
        });

        print('Étudiant $studentName inscrit au cours $courseName');
      }
    } catch (e) {
      print('Erreur inscription étudiant: $e');
      rethrow;
    }
  }

  // Get student attendance/grades statistics
  Future<Map<String, dynamic>> getTeacherStatistics() async {
    try {
      final userId = currentUserId;
      if (userId == null) return {};

      final coursesSnap = await _firestore
          .collection('courses')
          .where('teacherId', isEqualTo: userId)
          .count()
          .get();

      final gradesSnap = await _firestore
          .collection('results')
          .where('courseId', arrayContains: userId)
          .count()
          .get();

      return {
        'totalCourses': coursesSnap.count,
        'totalGradesSubmitted': gradesSnap.count,
        'averageStudentsPerCourse': 25,
      };
    } catch (e) {
      print(' Erreur stats professeur: $e');
      return {
        'totalCourses': 0,
        'totalGradesSubmitted': 0,
        'averageStudentsPerCourse': 0,
      };
    }
  }

  // Stream of teaching resources (real-time)
  Stream<List<Map<String, dynamic>>> getTeachingResourcesStream() {
    final userId = currentUserId;
    if (userId == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('documents')
        .where('uploadedBy', isEqualTo: userId)
        .orderBy('uploadDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => {
                  'id': doc.id,
                  'title': doc['title'] ?? 'Sans titre',
                  'type': doc['type'] ?? 'PDF',
                  'uploadDate': doc['uploadDate']?.toDate()?.toString() ?? '',
                  'courseId': doc['courseId'] ?? '',
                },
              )
              .toList(),
        )
        .handleError((e) {
          print('Erreur flux ressources: $e');
          return [];
        });
  }

  // Add teaching resource
  Future<void> addTeachingResource({
    required String title,
    required String type,
    required String courseId,
  }) async {
    try {
      final userId = currentUserId;
      if (userId == null) throw Exception('Utilisateur non connecté');

      await _firestore.collection('documents').add({
        'title': title,
        'type': type,
        'courseId': courseId,
        'uploadedBy': userId,
        'uploadDate': FieldValue.serverTimestamp(),
      });
      print('Ressource ajoutée: $title');
    } catch (e) {
      print('Erreur ajout ressource: $e');
      rethrow;
    }
  }

  // Get available documents from Firestore (official documents)
  Future<List<Map<String, dynamic>>> getAvailableDocuments() async {
    try {
      final userId = currentUserId;

      final snapshot = await _firestore
          .collection('documents')
          .where('uploadedBy', isNotEqualTo: userId ?? '')
          .limit(50)
          .get();

      print(' Documents disponibles reçus: ${snapshot.docs.length}');
      return snapshot.docs
          .map(
            (doc) => {
              'id': doc.id,
              'title': doc['title'] ?? 'Sans titre',
              'type': doc['type'] ?? 'PDF',
              'description': doc['description'] ?? '',
              'uploadDate': doc['uploadDate']?.toString() ?? '',
              'category': doc['category'] ?? 'Général',
            },
          )
          .toList();
    } catch (e) {
      print(' Erreur récupération documents disponibles: $e');
      return [];
    }
  }

  // Get teacher profile information
  Future<Map<String, dynamic>> getTeacherProfile() async {
    try {
      final userId = currentUserId;
      if (userId == null) return {};

      final doc = await _firestore.collection('users').doc(userId).get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        String firstName = data['firstName'] ?? '';
        String lastName = data['lastName'] ?? '';

        // Si firstName et lastName sont vides, on essaie de parser 'name'
        if (firstName.isEmpty && lastName.isEmpty && data.containsKey('name')) {
          String name = data['name'] ?? '';
          if (name.isNotEmpty) {
            List<String> parts = name.split(' ');
            if (parts.length > 1) {
              firstName = parts[0];
              lastName = parts.sublist(1).join(' ');
            } else {
              firstName = name;
            }
          }
        }

        if (firstName.isEmpty) firstName = 'Enseignant';

        return {
          'firstName': firstName,
          'lastName': lastName,
          'email': data['email'] ?? '',
          'department': data['department'] ?? '',
          'phone': data['phone'] ?? '',
          'profileImage': data['profileImage'] ?? '',
        };
      }
      return {
        'firstName': 'Enseignant',
        'lastName': '',
        'email': _auth.currentUser?.email ?? '',
      };
    } catch (e) {
      print(' Erreur récupération profil: $e');
      return {
        'firstName': 'Enseignant',
        'lastName': '',
        'email': _auth.currentUser?.email ?? '',
      };
    }
  }

  // Stream of teacher profile (real-time)
  Stream<Map<String, dynamic>> getTeacherProfileStream() {
    final userId = currentUserId;
    if (userId == null) {
      return Stream.value({
        'firstName': 'Enseignant',
        'lastName': '',
        'email': '',
      });
    }

    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            final data = doc.data() as Map<String, dynamic>;
            String firstName = data['firstName'] ?? '';
            String lastName = data['lastName'] ?? '';

            // Si firstName et lastName sont vides, on essaie de parser 'name'
            if (firstName.isEmpty &&
                lastName.isEmpty &&
                data.containsKey('name')) {
              String name = data['name'] ?? '';
              if (name.isNotEmpty) {
                List<String> parts = name.split(' ');
                if (parts.length > 1) {
                  firstName = parts[0];
                  lastName = parts.sublist(1).join(' ');
                } else {
                  firstName = name;
                }
              }
            }

            if (firstName.isEmpty) firstName = 'Enseignant';

            return {
              'firstName': firstName,
              'lastName': lastName,
              'email': data['email'] ?? '',
              'department': data['department'] ?? '',
              'phone': data['phone'] ?? '',
              'profileImage': data['profileImage'] ?? '',
            };
          }
          return {
            'firstName': 'Enseignant',
            'lastName': '',
            'email': _auth.currentUser?.email ?? '',
          };
        })
        .handleError((e) {
          print(' Erreur flux profil: $e');
          return {'firstName': 'Enseignant', 'lastName': '', 'email': ''};
        });
  }

  // méthodes pour le traitement des réclamations

  // methode pour générer les données de tests

  List<Map<String, dynamic>> _getMockReclamations() {
    return [
      {
        'id': 'mock1',
        'studentId': 'student123',
        'studentName': 'Amadou Diallo',
        'studentEmail': 'amadou.diallo@ufr.edu',
        'courseId': 'course1',
        'courseName': 'Algorithmique Avancée',
        'type': 'exam',
        'title': 'Réclamation examen final',
        'description':
            'Je pense que ma copie a été mal notée. J\'ai répondu correctement aux questions 2 et 3.',
        'initialGrade': 12.5,
        'requestedGrade': 16.0,
        'status': 'pending',
        'createdAt': DateTime.now().subtract(const Duration(days: 2)),
        'attachments': ['https://example.com/lettre1.pdf'],
        'professorResponse': null,
        'finalGrade': 0.0,
      },
      {
        'id': 'mock2',
        'studentId': 'student456',
        'studentName': 'Fatou Ndiaye',
        'studentEmail': 'fatou.ndiaye@ufr.edu',
        'courseId': 'course2',
        'courseName': 'Bases de Données',
        'type': 'homework',
        'title': 'Note devoir maison',
        'description':
            'Le corrigé indique que j\'ai faux à la question 5 mais ma réponse est correcte.',
        'initialGrade': 14.0,
        'requestedGrade': 17.0,
        'status': 'in_progress',
        'createdAt': DateTime.now().subtract(const Duration(days: 5)),
        'attachments': ['https://example.com/lettre2.pdf'],
        'professorResponse': 'Je vais revoir votre copie',
        'finalGrade': 0.0,
      },
      {
        'id': 'mock3',
        'studentId': 'student789',
        'studentName': 'Moussa Sow',
        'studentEmail': 'moussa.sow@ufr.edu',
        'courseId': 'course3',
        'courseName': 'Programmation Mobile',
        'type': 'project',
        'title': 'Réclamation projet Flutter',
        'description':
            'Mon projet fonctionnait parfaitement mais j\'ai eu une note faible.',
        'initialGrade': 10.0,
        'requestedGrade': 15.0,
        'status': 'resolved',
        'createdAt': DateTime.now().subtract(const Duration(days: 10)),
        'attachments': ['https://example.com/lettre3.pdf'],
        'professorResponse':
            'Après vérification, votre note a été corrigée à 15/20',
        'finalGrade': 15.0,
      },
      {
        'id': 'mock4',
        'studentId': 'student101',
        'studentName': 'Aissatou Fall',
        'studentEmail': 'aissatou.fall@ufr.edu',
        'courseId': 'course1',
        'courseName': 'Algorithmique Avancée',
        'type': 'exam',
        'title': 'Erreur de calcul de note',
        'description':
            'La somme des notes partielles ne correspond pas à la note finale.',
        'initialGrade': 8.0,
        'requestedGrade': 12.0,
        'status': 'rejected',
        'createdAt': DateTime.now().subtract(const Duration(days: 15)),
        'attachments': ['https://example.com/lettre4.pdf'],
        'professorResponse': 'Le calcul est correct, désolé',
        'finalGrade': 8.0,
      },
    ];
  }

  Stream<List<Map<String, dynamic>>> getTeacherReclamationsStream() {
    final userId = currentUserId;
    if (userId == null) {
      // Retourner des données de test même si pas d'utilisateur connecté
      print('Utilisateur non connecté, utilisation des données de test');
      return Stream.value(_getMockReclamations());
    }

    return _firestore
        .collection('courses')
        .where('teacherId', isEqualTo: userId)
        .snapshots()
        .asyncExpand((coursesSnapshot) {
          // Si pas de cours, retourner des données de test
          if (coursesSnapshot.docs.isEmpty) {
            print('Aucun cours trouvé, utilisation des données de test');
            return Stream.value(_getMockReclamations());
          }

          final courseIds = coursesSnapshot.docs.map((doc) => doc.id).toList();

          try {
            return _firestore
                .collection('reclamations')
                .where('courseId', whereIn: courseIds)
                .orderBy('createdAt', descending: true)
                .snapshots()
                .map((snapshot) {
                  // Si pas de réclamations, retourner des données de test
                  if (snapshot.docs.isEmpty) {
                    print(
                      'Aucune réclamation trouvée, utilisation des données de test',
                    );
                    return _getMockReclamations();
                  }

                  return snapshot.docs.map((doc) {
                    final data = doc.data();
                    return {
                      'id': doc.id,
                      'studentId': data['studentId'] ?? '',
                      'studentName': data['studentName'] ?? 'Étudiant',
                      'studentEmail': data['studentEmail'] ?? '',
                      'courseId': data['courseId'] ?? '',
                      'courseName': data['courseName'] ?? '',
                      'type': data['type'] ?? 'exam',
                      'title': data['title'] ?? 'Réclamation',
                      'description': data['description'] ?? '',
                      'initialGrade': (data['initialGrade'] ?? 0).toDouble(),
                      'requestedGrade': (data['requestedGrade'] ?? 0)
                          .toDouble(),
                      'status': data['status'] ?? 'pending',
                      'createdAt': (data['createdAt'] as Timestamp?)?.toDate(),
                      'attachments': List<String>.from(
                        data['attachments'] ?? [],
                      ),
                      'professorResponse': data['professorResponse'],
                      'finalGrade': (data['finalGrade'] ?? 0).toDouble(),
                    };
                  }).toList();
                });
          } catch (e) {
            print('Erreur Firestore: $e, utilisation des données de test');
            return Stream.value(_getMockReclamations());
          }
        });
  }

  /// Mettre à jour le statut d'une réclamation
  Future<void> updateReclamationStatus({
    required String reclamationId,
    required String status,
    String? professorResponse,
    double? finalGrade,
  }) async {
    try {
      Map<String, dynamic> updates = {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (professorResponse != null && professorResponse.isNotEmpty) {
        updates['professorResponse'] = professorResponse;
      }

      if (finalGrade != null) {
        updates['finalGrade'] = finalGrade;
      }

      await _firestore
          .collection('reclamations')
          .doc(reclamationId)
          .update(updates);

      // Si la réclamation est résolue et qu'une note finale est fournie
      if (status == 'resolved' && finalGrade != null) {
        await _updateStudentGradeAfterReclamation(reclamationId, finalGrade);
      }

      print('✅ Réclamation $reclamationId mise à jour: $status');
    } catch (e) {
      print('❌ Erreur mise à jour réclamation: $e');
      rethrow;
    }
  }

  /// Méthode helper pour mettre à jour la note de l'étudiant
  Future<void> _updateStudentGradeAfterReclamation(
    String reclamationId,
    double newGrade,
  ) async {
    try {
      final reclamationDoc = await _firestore
          .collection('reclamations')
          .doc(reclamationId)
          .get();

      if (!reclamationDoc.exists) {
        print('❌ Réclamation non trouvée');
        return;
      }

      final reclamationData = reclamationDoc.data();
      if (reclamationData == null) return;

      final courseId = reclamationData['courseId'];
      final studentId = reclamationData['studentId'];
      final courseName = reclamationData['courseName'] ?? '';

      if (courseId == null || studentId == null) {
        print('Données manquantes: courseId ou studentId');
        return;
      }

      final resultsQuery = await _firestore
          .collection('results')
          .where('courseId', isEqualTo: courseId)
          .where('studentId', isEqualTo: studentId)
          .limit(1)
          .get();

      if (resultsQuery.docs.isNotEmpty) {
        await resultsQuery.docs.first.reference.update({
          'grade': newGrade,
          'status': 'Validé (après réclamation)',
          'updatedAt': FieldValue.serverTimestamp(),
          'reclamationId': reclamationId,
        });
      } else {
        await _firestore.collection('results').add({
          'courseId': courseId,
          'courseName': courseName,
          'studentId': studentId,
          'grade': newGrade,
          'status': 'Validé (après réclamation)',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'reclamationId': reclamationId,
        });
      }
    } catch (e) {
      print('Erreur mise à jour note après réclamation: $e');
      rethrow;
    }
  }

  /// Obtenir les statistiques des réclamations
  Future<Map<String, dynamic>> getReclamationsStats() async {
    try {
      final userId = currentUserId;
      if (userId == null) return {};

      final coursesSnapshot = await _firestore
          .collection('courses')
          .where('teacherId', isEqualTo: userId)
          .get();

      if (coursesSnapshot.docs.isEmpty) {
        return {
          'total': 0,
          'pending': 0,
          'inProgress': 0,
          'resolved': 0,
          'rejected': 0,
        };
      }

      final courseIds = coursesSnapshot.docs.map((doc) => doc.id).toList();
      final reclamationsSnapshot = await _firestore
          .collection('reclamations')
          .where('courseId', whereIn: courseIds)
          .get();

      int total = reclamationsSnapshot.docs.length;
      int pending = 0;
      int inProgress = 0;
      int resolved = 0;
      int rejected = 0;

      for (var doc in reclamationsSnapshot.docs) {
        final status = doc['status'] ?? 'pending';
        switch (status) {
          case 'pending':
            pending++;
            break;
          case 'in_progress':
            inProgress++;
            break;
          case 'resolved':
            resolved++;
            break;
          case 'rejected':
            rejected++;
            break;
        }
      }

      return {
        'total': total,
        'pending': pending,
        'inProgress': inProgress,
        'resolved': resolved,
        'rejected': rejected,
      };
    } catch (e) {
      print('❌ Erreur stats réclamations: $e');
      return {};
    }
  }

  /// Uploader un fichier de réponse (optionnel)
  Future<String?> uploadProfessorResponseFile(
    File file,
    String reclamationId,
  ) async {
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('reclamations')
          .child('responses')
          .child('$reclamationId-${DateTime.now().millisecondsSinceEpoch}.pdf');

      final uploadTask = await storageRef.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      print('❌ Erreur upload fichier réponse: $e');
      return null;
    }
  }
}
