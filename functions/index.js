const { onDocumentWritten, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { FieldValue, getFirestore } = require("firebase-admin/firestore");

initializeApp();

const { getMessaging } = require("firebase-admin/messaging");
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

function ticketReference(request) {
  if (!request.auth) throw new HttpsError("unauthenticated", "Connexion requise.");
  const id = request.data?.ticketId;
  if (typeof id !== "string" || !/^[A-Za-z0-9]{20}$/.test(id)) {
    throw new HttpsError("invalid-argument", "Ticket invalide.");
  }
  return db.collection("tickets").doc(id);
}

exports.cancelPatientTicket = onCall(async (request) => {
  const ref = ticketReference(request);
  await db.runTransaction(async (tx) => {
    const ticket = await tx.get(ref);
    if (!ticket.exists || ticket.get("userId") !== request.auth.uid) {
      throw new HttpsError("permission-denied", "Ce ticket ne vous appartient pas.");
    }
    const status = ticket.get("statut");
    if (status === "annule") return;
    if (status !== "en_attente") {
      throw new HttpsError("failed-precondition", "Ce ticket n’est plus en attente.");
    }
    tx.update(ref, { statut: "annule", cancelledAt: FieldValue.serverTimestamp() });
  });
  return { ok: true };
});

exports.changeStaffTicketStatus = onCall(async (request) => {
  const ref = ticketReference(request);
  const status = request.data?.status;
  if (!["en_consultation", "termine"].includes(status)) {
    throw new HttpsError("invalid-argument", "Statut invalide.");
  }
  await db.runTransaction(async (tx) => {
    const staff = await tx.get(db.collection("staff").doc(request.auth.uid));
    if (!staff.exists) throw new HttpsError("permission-denied", "Accès personnel requis.");
    const ticket = await tx.get(ref);
    if (!ticket.exists) throw new HttpsError("not-found", "Ticket introuvable.");
    const previous = ticket.get("statut");
    const expected = status === "en_consultation" ? "en_attente" : "en_consultation";
    if (previous === status) return;
    if (previous !== expected) {
      throw new HttpsError("failed-precondition", "Le statut du ticket a changé.");
    }

    if (status === "en_consultation") {
      const day = ticket.get("dateKey");
      const number = ticket.get("ticketNumber");
      if (typeof day !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(day) ||
          !Number.isInteger(number) || number < 1) {
        throw new HttpsError("failed-precondition", "Ce ticket n’a pas de date ou de numéro valide.");
      }
      const serving = db.collection("counters").doc("serving_" + day);
      const counter = await tx.get(serving);
      if (number > (counter.data()?.value ?? 0)) tx.set(serving, { value: number }, { merge: true });
      tx.update(ref, { statut: status, consultationStartedAt: FieldValue.serverTimestamp() });
    } else {
      tx.update(ref, { statut: status, consultationCompletedAt: FieldValue.serverTimestamp() });
    }
  });
  return { ok: true };
});

function deviceRef(request) {
  if (!request.auth) throw new HttpsError("unauthenticated", "Connexion requise.");
  const fid = request.data?.fid;
  if (typeof fid !== "string" || !/^[A-Za-z0-9_-]{22}$/.test(fid)) {
    throw new HttpsError("invalid-argument", "Installation invalide.");
  }
  return db.collection("queuePushDevices").doc(fid);
}

exports.registerQueueDevice = onCall(async (request) => {
  const ref = deviceRef(request);
  await ref.set({ uid: request.auth.uid, updatedAt: FieldValue.serverTimestamp() });
  return { ok: true };
});

exports.unregisterQueueDevice = onCall(async (request) => {
  const ref = deviceRef(request);
  await db.runTransaction(async (tx) => {
    const doc = await tx.get(ref);
    if (doc.exists && doc.get("uid") === request.auth.uid) tx.delete(ref);
  });
  return { ok: true };
});

function cabinetToday() {
  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone: "Africa/Casablanca", year: "numeric", month: "2-digit", day: "2-digit",
  }).formatToParts(new Date());
  const get = (type) => parts.find((part) => part.type === type).value;
  return get("year") + "-" + get("month") + "-" + get("day");
}

exports.sendQueueAlert = onDocumentUpdated("tickets/{ticketId}", async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (Date.now() - Date.parse(event.time) > 5 * 60 * 1000) return;
  const now = before.statut !== "en_consultation" && after.statut === "en_consultation";
  const soon = after.statut === "en_attente" &&
    Number.isInteger(after.patientsAvant) && after.patientsAvant <= 2 &&
    (!Number.isInteger(before.patientsAvant) || before.patientsAvant > 2);
  if (!now && !soon) return;
  const type = now ? "called" : "soon";
  const ref = event.data.after.ref;
  const marker = db.collection("queuePushSent").doc(ref.id + "_" + type);
  const uid = await db.runTransaction(async (tx) => {
    const fresh = await tx.get(ref);
    const sent = await tx.get(marker);
    if (sent.exists || !fresh.exists || !fresh.get("userId")) return null;
    if (now && fresh.get("statut") !== "en_consultation") return null;
    if (soon && (fresh.get("statut") !== "en_attente" ||
        fresh.get("dateKey") !== cabinetToday() || !(fresh.get("patientsAvant") <= 2))) return null;
    tx.create(marker, { createdAt: FieldValue.serverTimestamp() });
    return fresh.get("userId");
  });
  if (!uid) return;
  const devices = await db.collection("queuePushDevices").where("uid", "==", uid).get();
  const results = await Promise.allSettled(devices.docs.map((device) => {
    const updated = device.get("updatedAt");
    if (!updated || Date.now() - updated.toMillis() > 60 * 24 * 60 * 60 * 1000) return;
    return getMessaging().send({
      fid: device.id,
      notification: {
        title: now ? "C’est votre tour" : "Votre tour approche",
        body: "Ouvrez DentalQueue pour consulter votre ticket.",
      },
      android: { priority: "high", ttl: 5 * 60 * 1000,
        notification: { tag: marker.id } },
    });
  }));
  if (results.some((result) => result.status === "rejected")) {
    console.warn("Certaines alertes de file n’ont pas été livrées.");
  }
});
