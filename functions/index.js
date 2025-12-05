const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

// Fungsi untuk memproses pending notifications
exports.processPendingNotifications = functions.pubsub
  .schedule('every 1 minutes')
  .onRun(async (context) => {
    const db = admin.firestore();
    
    try {
      // Ambil pending notifications
      const snapshot = await db.collection('pending_notifications')
        .where('status', '==', 'pending')
        .limit(10)
        .get();

      const batch = db.batch();
      
      for (const doc of snapshot.docs) {
        const data = doc.data();
        
        // Kirim FCM notification
        const message = {
          notification: {
            title: data.title,
            body: data.body,
          },
          data: data.data || {},
          tokens: data.tokens,
        };

        try {
          const response = await admin.messaging().sendMulticast(message);
          console.log(`Sent notification to ${response.successCount} devices`);
          
          // Update status menjadi sent
          batch.update(doc.ref, {
            status: 'sent',
            sentAt: admin.firestore.FieldValue.serverTimestamp(),
            successCount: response.successCount,
            failureCount: response.failureCount,
          });
          
        } catch (error) {
          console.error('Error sending notification:', error);
          batch.update(doc.ref, {
            status: 'failed',
            error: error.message,
            failedAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        }
      }
      
      await batch.commit();
      console.log('Processed pending notifications');
      
    } catch (error) {
      console.error('Error processing notifications:', error);
    }
  });

// Fungsi untuk memproses scheduled reminders
exports.processScheduledReminders = functions.pubsub
  .schedule('every 5 minutes')
  .onRun(async (context) => {
    const db = admin.firestore();
    const now = admin.firestore.Timestamp.now();
    const windowStart = new admin.firestore.Timestamp(now.seconds - 300, 0); // 5 menit yang lalu
    const windowEnd = new admin.firestore.Timestamp(now.seconds + 300, 0);   // 5 menit ke depan
    
    try {
      const snapshot = await db.collection('scheduled_notifications')
        .where('status', '==', 'scheduled')
        .where('waktuPengingat', '>=', windowStart)
        .where('waktuPengingat', '<=', windowEnd)
        .get();

      for (const doc of snapshot.docs) {
        const data = doc.data();
        
        if (data.type === 'rapat_reminder' && data.targetTokens && data.targetTokens.length > 0) {
          const message = {
            notification: {
              title: '📅 Pengingat Rapat',
              body: `Rapat "${data.judulRapat}" akan dimulai dalam 2 jam di ${data.lokasi}`,
            },
            data: {
              type: 'rapat_reminder',
              rapatId: data.rapatId,
              judulRapat: data.judulRapat,
              lokasi: data.lokasi,
              linkOnline: data.linkOnline || '',
            },
            tokens: data.targetTokens,
          };

          try {
            const response = await admin.messaging().sendMulticast(message);
            console.log(`Sent rapat reminder to ${response.successCount} devices`);
            
            // Update status
            await doc.ref.update({
              status: 'sent',
              sentAt: admin.firestore.FieldValue.serverTimestamp(),
              successCount: response.successCount,
              failureCount: response.failureCount,
            });
            
          } catch (error) {
            console.error('Error sending rapat reminder:', error);
            await doc.ref.update({
              status: 'failed',
              error: error.message,
              failedAt: admin.firestore.FieldValue.serverTimestamp(),
            });
          }
        }
      }
      
    } catch (error) {
      console.error('Error processing scheduled reminders:', error);
    }
  });