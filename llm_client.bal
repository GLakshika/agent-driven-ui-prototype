import ballerina/http;

configurable string groqApiKey = ?;

function callLLM(string prompt) returns json|error {
    http:Client clients = check new ("https://api.groq.com");

    http:Request request = new;
    request.setHeader("Authorization", "Bearer " + groqApiKey);
    request.setHeader("Content-Type", "application/json");

    json payload = {
        model: "openai/gpt-oss-120b",
        messages: [
            {
                role: "user",
                content: prompt
            }
        ]
    };

    request.setJsonPayload(payload);

    http:Response response = check clients->post("/openai/v1/chat/completions", request);

    return check response.getJsonPayload();
}