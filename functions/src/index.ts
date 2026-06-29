import {setGlobalOptions} from "firebase-functions";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";
import * as admin from "firebase-admin";

admin.initializeApp();

setGlobalOptions({
    maxInstances: 10,
});

export const sendPushOnNotificationCreated = onDocumentCreated(
    "users/{userId}/notifications/{notificationId}",
    async (event) => {
        const snapshot = event.data;

        if (!snapshot) {
            return;
        }

        const userId = event.params.userId;
        const notificationId = event.params.notificationId;
        const notification = snapshot.data();

        const title = readString(notification.title, "Mito o Realidad");
        const body = readString(notification.message, "Tienes una nueva notificación.");
        const route = readString(notification.route, "home");
        const type = readString(notification.type, "info");
        const relatedId = readString(notification.relatedId, "");

        const userSnapshot = await admin
            .firestore()
            .collection("users")
            .doc(userId)
            .get();

        const user = userSnapshot.data();

        if (!user) {
            logger.warn("User not found for push notification", {
                userId,
                notificationId,
            });
            return;
        }

        const tokens = readTokens(user);

        if (tokens.length === 0) {
            logger.info("User has no FCM tokens", {
                userId,
                notificationId,
            });
            return;
        }

        const response = await admin.messaging().sendEachForMulticast({
            tokens,
            notification: {
                title,
                body,
            },
            data: {
                route,
                type,
                relatedId,
                notificationId,
            },
            android: {
                priority: "high",
                notification: {
                    channelId: "high_importance_channel",
                    sound: "default",
                },
            },
            apns: {
                payload: {
                    aps: {
                        sound: "default",
                    },
                },
            },
        });

        const invalidTokens: string[] = [];

        response.responses.forEach((sendResponse, index) => {
            if (!sendResponse.success) {
                const code = sendResponse.error?.code ?? "";

                logger.warn("Push send failed", {
                    userId,
                    notificationId,
                    token: tokens[index],
                    code,
                    message: sendResponse.error?.message,
                });

                if (
                    code === "messaging/registration-token-not-registered" ||
                    code === "messaging/invalid-registration-token"
                ) {
                    invalidTokens.push(tokens[index]);
                }
            }
        });

        if (invalidTokens.length > 0) {
            await admin
                .firestore()
                .collection("users")
                .doc(userId)
                .update({
                    fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
                });
        }

        logger.info("Push notification processed", {
            userId,
            notificationId,
            successCount: response.successCount,
            failureCount: response.failureCount,
        });
    },
);

function readString(value: unknown, fallback: string): string {
    if (typeof value === "string" && value.trim().length > 0) {
        return value;
    }

    return fallback;
}

function readTokens(user: FirebaseFirestore.DocumentData): string[] {
    const fcmTokens = user.fcmTokens;

    if (Array.isArray(fcmTokens)) {
        return fcmTokens
            .filter((token) => typeof token === "string" && token.trim().length > 0)
            .map((token) => token.trim());
    }

    const lastFcmToken = user.lastFcmToken;

    if (typeof lastFcmToken === "string" && lastFcmToken.trim().length > 0) {
        return [lastFcmToken.trim()];
    }

    return [];
}