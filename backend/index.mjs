import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient, UpdateCommand } from "@aws-sdk/lib-dynamodb";

// Alustetaan tietokantayhteys
const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);

export const handler = async (event) => {
    try {
        // Kasvatetaan 'käynnit' arvoa yhdellä DynamoDB:ssä
        const command = new UpdateCommand({
            TableName: "CloudDash-Visitors",
            Key: { id: "laskuri" },
            UpdateExpression: "ADD kaynnit :inc",
            ExpressionAttributeValues: {
                ":inc": 1
            },
            ReturnValues: "UPDATED_NEW"
        });

        const response = await docClient.send(command);
        const count = response.Attributes.kaynnit;

        return {
            statusCode: 200,
            headers: {
                "Content-Type": "application/json",
                "Access-Control-Allow-Origin": "*" 
            },
            body: JSON.stringify({
                message: `Tietokanta yhdistetty! Olet kävijä numero ${count}.`,
                timestamp: new Date().toISOString()
            })
        };
    } catch (error) {
        console.error(error);
        return {
            statusCode: 500,
            body: JSON.stringify({ message: "Virhe tietokantayhteydessä." })
        };
    }
};