const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const csvPath = path.join(__dirname, 'daily_questions.csv');

function parseCsvLine(line) {
    const result = [];
    let current = '';
    let insideQuotes = false;

    for (let i = 0; i < line.length; i++) {
        const char = line[i];

        if (char === '"') {
            insideQuotes = !insideQuotes;
            continue;
        }

        if (char === ',' && !insideQuotes) {
            result.push(current.trim());
            current = '';
            continue;
        }

        current += char;
    }

    result.push(current.trim());
    return result;
}

function normalizeBoolean(value) {
    return value.toLowerCase() === 'true';
}

function readQuestionsFromCsv() {
    const content = fs.readFileSync(csvPath, 'utf8');
    const lines = content
        .split(/\r?\n/)
        .map((line) => line.trim())
        .filter((line) => line.length > 0);

    const header = lines[0];
    const expectedHeader =
        'date,id,question,correctAnswer,explanation,category';

    if (header !== expectedHeader) {
        throw new Error(
            `Cabecera CSV incorrecta. Esperado: ${expectedHeader}`
        );
    }

    const groupedByDate = {};

    for (let i = 1; i < lines.length; i++) {
        const [
            date,
            id,
            question,
            correctAnswer,
            explanation,
            category,
        ] = parseCsvLine(lines[i]);

        if (!date || !id || !question || !correctAnswer || !explanation || !category) {
            throw new Error(`Fila incompleta en línea ${i + 1}`);
        }

        if (!groupedByDate[date]) {
            groupedByDate[date] = [];
        }

        groupedByDate[date].push({
            id,
            question,
            correctAnswer: normalizeBoolean(correctAnswer),
            explanation,
            category,
        });
    }

    return groupedByDate;
}

async function uploadQuestions() {
    const serviceAccount = require('./serviceAccountKey.json');

    admin.initializeApp({
        credential: admin.credential.cert(serviceAccount),
    });
    const db = admin.firestore();
    const groupedQuestions = readQuestionsFromCsv();

    const dates = Object.keys(groupedQuestions).sort();

    console.log(`Fechas detectadas: ${dates.length}`);

    for (const date of dates) {
        const questions = groupedQuestions[date];

        if (questions.length !== 3) {
            console.warn(
                `Aviso: ${date} tiene ${questions.length} preguntas en vez de 3.`
            );
        }

        await db.collection('daily_questions').doc(date).set({
            date,
            questions,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        console.log(`Subido ${date}: ${questions.length} preguntas`);
    }

    console.log('Subida completada correctamente.');
}

uploadQuestions().catch((error) => {
    console.error('Error subiendo preguntas:', error);
    process.exit(1);
});