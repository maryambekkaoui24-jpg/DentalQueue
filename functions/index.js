const { onDocumentWritten } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();

exports.updateQueuePositions = onDocumentWritten(
  "tickets/{ticketId}",
  async (event) => {
    const before = event.data.before.exists
      ? event.data.before.data()
      : null;

    const after = event.data.after.exists
      ? event.data.after.data()
      : null;

    if (!after) return;

    if (
      before &&
      before.statut === after.statut &&
      before.dateKey === after.dateKey &&
      before.ticketNumber === after.ticketNumber
    ) {
      return;
    }

    const dateKey = after.dateKey;

    if (!dateKey) return;

    const snapshot = await db.collection("tickets")
      .where("dateKey", "==", dateKey)
      .where("statut", "==", "en_attente")
      .get();

    const tickets = snapshot.docs.sort(
      (a, b) =>
        (a.data().ticketNumber || 0) -
        (b.data().ticketNumber || 0)
    );

    const batch = db.batch();

    tickets.forEach((doc, index) => {
      batch.update(doc.ref, {
        position: index + 1,
        patientsAvant: index
      });
    });

    if (tickets.length > 0) {
      await batch.commit();
    }

    const currentRef = db.collection("tickets")
      .doc(event.params.ticketId);

    const current = await currentRef.get();

    if (
      current.exists &&
      current.data().statut !== "en_attente"
    ) {
      await currentRef.update({
        position: 0,
        patientsAvant: 0
      });
    }
  }
);