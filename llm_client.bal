import ballerina/http;

configurable string groqApiKey = ?;

type ChatMessage record {
    string role;
    string content;
};

type ChatChoice record {
    ChatMessage message;
};

type ChatCompletionResponse record {
    ChatChoice[] choices;
};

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
        ],
        response_format: {
            "type": "json_object"
        }
    };

    request.setJsonPayload(payload);

    http:Response response = check clients->post("/openai/v1/chat/completions", request);

    return check response.getJsonPayload();
}

function buildComponentSelectionPrompt(string userPrompt) returns string {
    string catalog = getCatalogDescription();

    string prompt = "You are a UI workflow planning agent.\n\n" +
        catalog + "\n\n" +
        "User request:\n" + userPrompt + "\n\n" +
        "Instructions:\n" +
        "1. Select only components that are relevant to the user request.\n" +
        "2. Select components from the available catalog only.\n" +
        "3. Arrange components in the correct execution order.\n" +
        "4. Do not invent new components.\n" +
        "5. Return your response as JSON only.\n\n" +
        "Required JSON format:\n" +
        "{\"components\":[{\"type\":\"HTTP\",\"reason\":\"reason for selection\"}]}";

    return prompt;
}

function selectComponentsWithLLM(string userPrompt) returns json|error {
    string prompt = buildComponentSelectionPrompt(userPrompt);

    json response = check callLLM(prompt);

    ChatCompletionResponse chatCompletion = check response.cloneWithType();
    string content = chatCompletion.choices[0].message.content;

    json selections = check content.fromJsonString();

    return selections;
}