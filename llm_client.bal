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

    json responseBody = check response.getJsonPayload();

    if response.statusCode < 200 || response.statusCode >= 300 {
        return error(
            "Groq API request failed. HTTP status: " +
            response.statusCode.toString() +
            ". Response: " +
            responseBody.toJsonString()
        );
    }

    return responseBody;
}

function buildComponentSelectionPrompt(string userPrompt) returns string {
    string catalog = getCatalogDescription();

    string prompt = "You are an integration workflow planning agent.\n\n" +
        catalog + "\n\n" +
        "User request:\n" + userPrompt + "\n\n" +
        "Your task:\n" +
        "1. Understand the user's intended integration workflow.\n" +
        "2. Briefly describe your workflow plan in the plan field.\n" +
        "3. Select only the necessary components from the provided catalog.\n" +
        "4. Arrange components in the correct execution order.\n" +
        "5. Do not select components that are not required.\n" +
        "6. Do not invent components outside the catalog.\n" +
        "7. Include a concise reason for every selected component.\n" +
        "8. Every component object must contain both type and reason fields.\n" +
        "9. Never return incomplete, null or empty component objects.\n" +
        "10. Only use component types that exist in the provided catalog.\n" +
        "11. If no catalog component is required, return an empty components array.\n" +
        "12. Return valid JSON only. Do not include markdown, explanations or text outside JSON.\n\n" +
        "Required JSON format:\n" +
        "{\"plan\":\"Brief workflow plan\",\"components\":[{\"type\":\"HTTP\",\"reason\":\"reason\"},{\"type\":\"TRANSFORM\",\"reason\":\"reason\"}]}\n\n" +
        "The components array must follow execution order.";

    return prompt;
}
function selectComponentsWithLLM(string userPrompt) returns json|error {
    string prompt = buildComponentSelectionPrompt(userPrompt);

    json response = check callLLM(prompt);

    ChatCompletionResponse chatCompletion =
        check response.cloneWithType();

    // Check whether the LLM returned any choices.
    if chatCompletion.choices.length() == 0 {
        return error("The LLM returned an empty response.");
    }

    // Extract the response content.
    string content = chatCompletion.choices[0].message.content;

    // Check whether the response content is empty.
    if content.trim().length() == 0 {
        return error("The LLM returned empty content.");
    }

    // Parse the JSON returned by the LLM.
    json selections = check content.fromJsonString();

    return selections;
}