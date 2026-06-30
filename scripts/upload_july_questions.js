const admin = require("firebase-admin");
const XLSX = require("xlsx");

const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    projectId: "mito-o-realidad-76251",
});

const db = admin.firestore();
const filePath = "mito_o_realidad_preguntas_julio_2026.xlsx";

function readBoolean(value) {
    if (value === true) return true;
    if (value === false) return false;

    const text = String(value).trim().toLowerCase();

    return text === "true" || text === "verdadero" || text === "realidad" || text === "1";
}

function cleanString(value, fallback = "") {
    if (value === undefined || value === null) return fallback;

    const text = String(value).trim();

    return text.length > 0 ? text : fallback;
}

async function uploadDailyQuestions(workbook) {
    const sheet = workbook.Sheets["Daily_July_2026"];

    if (!sheet) {
        throw new Error("No existe la hoja Daily_July_2026");
    }

    const rows = XLSX.utils.sheet_to_json(sheet);

    const groupedByDate = new Map();

    for (const row of rows) {
        const date = cleanString(row.documentId || row.date);
        const id = cleanString(row.id);
        const question = cleanString(row.question);
        const explanation = cleanString(row.explanation);
        const category = cleanString(row.category, "General");
        const difficulty = cleanString(row.difficulty, "medium");

        if (!date || !id || !question || !explanation) {
            console.log("Fila diaria ignorada por datos incompletos:", row);
            continue;
        }

        const item = {
            id,
            question,
            correctAnswer: readBoolean(row.correctAnswer),
            explanation,
            category,
            difficulty,
        };

        if (!groupedByDate.has(date)) {
            groupedByDate.set(date, []);
        }

        groupedByDate.get(date).push(item);
    }

    const batch = db.batch();

    for (const [date, questions] of groupedByDate.entries()) {
        if (questions.length !== 3) {
            console.log(`Aviso: ${date} tiene ${questions.length} preguntas`);
        }

        batch.set(db.collection("daily_questions").doc(date), {
            date,
            questions,
            active: true,
            month: "2026-07",
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    }

    await batch.commit();

    console.log(`Daily questions uploaded: ${groupedByDate.size} days`);
}

async function uploadChallengeQuestions(workbook) {
    const sheet = workbook.Sheets["Challenge_July_2026"];

    if (!sheet) {
        throw new Error("No existe la hoja Challenge_July_2026");
    }

    const rows = XLSX.utils.sheet_to_json(sheet);

    const batch = db.batch();

    let count = 0;

    for (const row of rows) {
        const id = cleanString(row.id);
        const question = cleanString(row.question);
        const explanation = cleanString(row.explanation);
        const category = cleanString(row.category, "General");
        const difficulty = cleanString(row.difficulty, "medium");

        if (!id || !question || !explanation) {
            console.log("Fila de desafío ignorada por datos incompletos:", row);
            continue;
        }

        batch.set(db.collection("challenge_questions").doc(id), {
            id,
            question,
            correctAnswer: readBoolean(row.correctAnswer),
            explanation,
            category,
            difficulty,
            active: true,
            month: "2026-07",
            usedCount: 0,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        count += 1;
    }

    await batch.commit();

    console.log(`Challenge questions uploaded: ${count}`);
}

async function main() {
    const workbook = XLSX.readFile(filePath);

    await uploadDailyQuestions(workbook);
    await uploadChallengeQuestions(workbook);

    console.log("Upload finished successfully.");
}

main().catch((error) => {
    console.error(error);
    process.exit(1);
});