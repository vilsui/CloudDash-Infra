// backend/index.mjs
export const handler = async (event) => {
    console.log("Pyyntö vastaanotettu!");
    
    return {
        statusCode: 200,
        headers: {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*" // Tärkeä! Sallii selaimen hakea dataa
        },
        body: JSON.stringify({
            message: "Tervehdys CloudDash-backendistä!",
            timestamp: new Date().toISOString()
        })
    };
};