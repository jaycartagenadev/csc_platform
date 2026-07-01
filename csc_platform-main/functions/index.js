const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

/**
 * Send push notification when a new announcement is created
 */
exports.onNewAnnouncement = onDocumentCreated(
  "announcements/{announcementId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const data = snapshot.data();
    const title = data.title || "New Announcement";
    const description = data.description || data.content || "";

    const message = {
      topic: "all_users",
      notification: {
        title: "📢 " + title,
        body: description.length > 100
          ? description.substring(0, 100) + "..."
          : description,
      },
      data: {
        type: "announcement",
        id: event.params.announcementId,
        title: title,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "csc_platform_notifications",
          priority: "high",
          defaultSound: true,
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1,
          },
        },
      },
    };

    try {
      await getMessaging().send(message);
      console.log("Announcement notification sent:", title);
    } catch (error) {
      console.error("Error sending announcement notification:", error);
    }
  }
);

/**
 * Send push notification when a new event is created
 */
exports.onNewEvent = onDocumentCreated(
  "events/{eventId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const data = snapshot.data();
    const title = data.title || "New Event";
    const description = data.description || data.content || "";

    const message = {
      topic: "all_users",
      notification: {
        title: "🎉 New Event: " + title,
        body: description.length > 100
          ? description.substring(0, 100) + "..."
          : description,
      },
      data: {
        type: "event",
        id: event.params.eventId,
        title: title,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "csc_platform_notifications",
          priority: "high",
          defaultSound: true,
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1,
          },
        },
      },
    };

    try {
      await getMessaging().send(message);
      console.log("Event notification sent:", title);
    } catch (error) {
      console.error("Error sending event notification:", error);
    }
  }
);

/**
 * Send push notification when a new election is created or becomes active
 */
exports.onNewElection = onDocumentCreated(
  "elections/{electionId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const data = snapshot.data();
    const title = data.title || "New Election";
    const description = data.description || "";

    const message = {
      topic: "all_users",
      notification: {
        title: "🗳️ Election: " + title,
        body: description.length > 100
          ? description.substring(0, 100) + "..."
          : (description || "A new election is now available. Cast your vote!"),
      },
      data: {
        type: "election",
        id: event.params.electionId,
        title: title,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "csc_platform_notifications",
          priority: "high",
          defaultSound: true,
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1,
          },
        },
      },
    };

    try {
      await getMessaging().send(message);
      console.log("Election notification sent:", title);
    } catch (error) {
      console.error("Error sending election notification:", error);
    }
  }
);
