import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sitika_app/models/feedback_model.dart';

class FeedbackService {
  final CollectionReference _feedbackCollection =
      FirebaseFirestore.instance.collection('feedback');

  Future<void> sendFeedback(FeedbackModel feedback) async {
    await _feedbackCollection.add(feedback.toMap());
  }

  Stream<List<FeedbackModel>> getFeedbacks() {
    return _feedbackCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => FeedbackModel.fromMap(
                doc.id, doc.data() as Map<String, dynamic>))
            .toList());
  }

  Future<void> markAsRead(String feedbackId) async {
    await _feedbackCollection.doc(feedbackId).update({'isRead': true});
  }
}
