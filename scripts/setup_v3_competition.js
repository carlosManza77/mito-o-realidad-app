const admin = require("firebase-admin");

const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    projectId: "mito-o-realidad-76251",
});

const db = admin.firestore();

function getMonthSeasonId(date) {
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, "0");

    return `${year}-${month}`;
}

function getWeekId(date) {
    const current = new Date(date);
    const day = current.getDay() || 7;

    current.setDate(current.getDate() - day + 1);

    const yearStart = new Date(current.getFullYear(), 0, 1);
    const days = Math.floor((current - yearStart) / 86400000);
    const week = Math.ceil((days + yearStart.getDay() + 1) / 7);

    return `${current.getFullYear()}-W${String(week).padStart(2, "0")}`;
}

function startOfMonth(date) {
    return new Date(date.getFullYear(), date.getMonth(), 1);
}

function endOfMonth(date) {
    return new Date(
        date.getFullYear(),
        date.getMonth() + 1,
        0,
        23,
        59,
        59,
        999,
    );
}

function startOfWeek(date) {
    const current = new Date(date);
    const day = current.getDay() || 7;

    current.setDate(current.getDate() - day + 1);
    current.setHours(0, 0, 0, 0);

    return current;
}

function endOfWeek(date) {
    const start = startOfWeek(date);
    const end = new Date(start);

    end.setDate(start.getDate() + 6);
    end.setHours(23, 59, 59, 999);

    return end;
}

async function setupSeason(now) {
    const seasonId = getMonthSeasonId(now);

    await db.collection("seasons").doc(seasonId).set(
        {
            id: seasonId,
            name: `Temporada ${seasonId}`,
            theme: "Competición diaria",
            startsAt: admin.firestore.Timestamp.fromDate(startOfMonth(now)),
            endsAt: admin.firestore.Timestamp.fromDate(endOfMonth(now)),
            status: "active",
            categories: [
                "science",
                "animals",
                "history",
                "geography",
                "sports",
                "movies",
                "space",
                "health",
                "general",
            ],
            rules: {
                weeklyRewardsEnabled: true,
                categoryTitlesEnabled: true,
                missionsEnabled: true,
            },
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
    );

    console.log(`Season ready: ${seasonId}`);

    return seasonId;
}

async function setupWeeklyCompetition(now, seasonId) {
    const weekId = getWeekId(now);

    await db.collection("weekly_competitions").doc(weekId).set(
        {
            id: weekId,
            seasonId,
            startsAt: admin.firestore.Timestamp.fromDate(startOfWeek(now)),
            endsAt: admin.firestore.Timestamp.fromDate(endOfWeek(now)),
            status: "active",
            rewards: {
                first: 30,
                second: 20,
                third: 10,
                top10: 5,
            },
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
    );

    console.log(`Weekly competition ready: ${weekId}`);
}

async function main() {
    const now = new Date();

    const seasonId = await setupSeason(now);

    await setupWeeklyCompetition(now, seasonId);

    console.log("V3 competition setup finished successfully.");
}

main().catch((error) => {
    console.error(error);
    process.exit(1);
});